import CoreDiagram

extension AgentToolRunner {
  /// get_changes: what the person changed since this reader last saw the diagram, as a short
  /// summary; then this reader has seen it. With nothing new, it says so and repeats the last
  /// summary told, for reference. A diagram closed since it was opened is refused, untouched.
  func getChanges(_ arguments: ToolArguments) throws(AgentToolError) -> String {
    let name = try DiagramName(validating: arguments.string("diagram") ?? "")
    let file = project.fileURL(for: name)
    guard let seenBefore = seen.seenDiagram(for: file) else {
      throw .notOpened(diagram: name.rawValue)
    }
    guard !seen.isClosed(file) else {
      throw .closed(diagram: name.rawValue)
    }

    let now = try readDiagram(named: name)
    let lines = ChangeSummary.lines(from: seenBefore.diagram, to: now)
    guard !lines.isEmpty else {
      seen.markSeen(now, in: file, summary: nil)
      let nothing = "Nothing new from the person in \(name.rawValue) since you last looked."
      return seenBefore.summary.map { summary in
        "\(nothing) Last told:\n\(summary)"
      } ?? nothing
    }

    let summary = ChangeSummary.text(lines)
    seen.markSeen(now, in: file, summary: summary)
    return "The person changed \(name.rawValue) since you last looked:\n\(summary)"
  }
}
