import CoreDiagram
import DiagramFiles

extension AgentToolRunner {
  /// list_diagrams: the name and title of every diagram file in the project's diagrams folder,
  /// sorted. A file that cannot be read is listed with a note; no folder is no diagrams.
  func listDiagrams() throws(AgentToolError) -> String {
    let folder = project.diagramsFolder
    let names: [String]
    do throws(FolderListingError) {
      names = try lister.fileNames(in: folder)
    } catch {
      switch error {
      case let .cannotList(reason):
        throw .cannotListFolder(path: folder.path, reason: reason)
      }
    }

    let files = names.filter { name in
      name.hasSuffix(Self.diagramExtension) && !name.hasPrefix(".")
    }.sorted { first, second in
      first.dropLast(Self.diagramExtension.count) < second.dropLast(Self.diagramExtension.count)
    }
    guard !files.isEmpty else {
      return "No diagrams yet. Make one with open_diagram."
    }

    let heading = files.count == 1 ? "1 diagram:" : "\(files.count) diagrams:"
    return ([heading] + files.map(line(for:))).joined(separator: "\n")
  }

  private static let diagramExtension = ".diagram"

  /// One file's line: its name and title, or why it cannot be read.
  private func line(for fileName: String) -> String {
    let stem = String(fileName.dropLast(Self.diagramExtension.count))
    guard let name = try? DiagramName(validating: stem) else {
      let slug = Diagram(title: "", direction: .down).newShapeIdentifier(titled: stem)
      return """
      \(fileName): not a name the tools open; rename the file to a slug such as \
      \(slug.rawValue).
      """
    }

    do throws(DiagramFileAccessError) {
      let diagram = try files.readDiagram(at: project.fileURL(for: name))
      return "\(stem): \"\(diagram.title)\""
    } catch {
      return "\(stem): not readable. \(Self.unreadableNote(error))"
    }
  }

  private static func unreadableNote(_ error: DiagramFileAccessError) -> String {
    switch error {
    case let .notADiagram(fileError):
      fileError.sentence
    case let .unreadable(reason):
      "\(reason)."
    case .timedOut:
      "The app that has it open did not answer."
    case .noSuchFile, .cannotWrite, .changeFailed:
      "It could not be read."
    }
  }
}
