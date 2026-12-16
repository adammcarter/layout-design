import CoreDiagram
import DiagramFiles
import Foundation

extension AgentToolRunner {
  /// open_diagram: makes the diagram's file when it is new, titled and flowing down, or opens
  /// it as it is, telling what the person changed since this reader last saw it, even if it was
  /// closed meanwhile, and opening it again; then asks the system to show it, unless told not to.
  func openDiagram(_ arguments: ToolArguments) async throws(AgentToolError) -> String {
    let name = try DiagramName(validating: arguments.string("diagram") ?? "")
    let file = project.fileURL(for: name)
    let title = arguments.string("title").flatMap { title in
      title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : title
    } ?? name.rawValue

    let diagram: Diagram
    let isNew: Bool
    if let existing = try existingDiagram(named: name) {
      diagram = existing
      isNew = false
      markRead(existing, named: name)
    } else {
      diagram = try makeDiagram(named: name, titled: title, in: file.deletingLastPathComponent())
      isNew = true
      markSeen(diagram, named: name)
    }
    seen.reopen(file)

    let opened = """
    \(isNew ? "Made" : "Opened") the diagram "\(diagram.title)" at \(file.path). It holds \
    \(DiagramReadout.summary(of: diagram)).
    """
    let told = takeNews()
    guard arguments.bool("show") ?? true else {
      return ([opened] + told).joined(separator: "\n")
    }

    let shown: String
    do throws(DiagramShowingError) {
      try await shower.show(file)
      shown = opened + " The Mac app has been asked to show it, behind the windows in front."
    } catch {
      shown = opened + " " + Self.showingSentence(error)
    }
    return ([shown] + told).joined(separator: "\n")
  }

  /// The diagram of the name, or nil when it has no file yet.
  private func existingDiagram(named name: DiagramName) throws(AgentToolError) -> Diagram? {
    do throws(DiagramFileAccessError) {
      return try files.readDiagram(at: project.fileURL(for: name))
    } catch {
      if case .noSuchFile = error {
        return nil
      }
      throw AgentToolError(diagram: name, access: error)
    }
  }

  /// A new file for the diagram, empty, titled and flowing down. It starts from an untitled
  /// diagram that the change titles, since an update that changes nothing writes nothing.
  private func makeDiagram(
    named name: DiagramName,
    titled title: String,
    in folder: URL,
  ) throws(AgentToolError) -> Diagram {
    do throws(FolderMakingError) {
      try folders.makeFolder(at: folder)
    } catch {
      switch error {
      case let .cannotMake(reason):
        throw .cannotMakeFolder(path: folder.path, reason: reason)
      }
    }

    let untitled = Diagram(title: "", direction: .down)
    return try updateDiagram(named: name, startingFrom: untitled) { diagram in
      diagram == untitled ? try diagram.applying([.setTitle(title)]) : diagram
    }.after
  }

  private static func showingSentence(_ error: DiagramShowingError) -> String {
    let reason = switch error {
    case let .couldNotStart(reason):
      "the system's open command could not start (\(reason))"
    case let .failed(status):
      "the system's open command failed with status \(status)"
    }
    return """
    It could not be shown: \(reason). The diagram is saved; the person can open the file \
    themselves.
    """
  }
}
