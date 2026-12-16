import CoreDiagram
import Foundation

/// What the person changed in one diagram since this reader last saw it, read just now.
struct DiagramNews {
  let file: URL
  let now: Diagram
  let lines: [String]

  /// The sentence that ends what the watcher and the hook tell, so the agent does not repeat
  /// the person's edits back to them.
  static let advice = """
  Do not list these back to the person; act on one only if it changes your work.
  """

  /// The diagram's name, from its file.
  var name: String {
    file.deletingPathExtension().lastPathComponent
  }

  /// The news for the diagram read now from the file, or nil when this reader has not seen it
  /// or the person changed nothing noticeable.
  init?(
    file: URL,
    now: Diagram,
    seen: any SeenDiagramStoring,
  ) {
    guard let seenBefore = seen.seenDiagram(for: file) else {
      return nil
    }

    let lines = ChangeSummary.lines(from: seenBefore.diagram, to: now)
    guard !lines.isEmpty else {
      return nil
    }

    self.file = file
    self.now = now
    self.lines = lines
  }

  /// Records the diagram as told: this reader has seen it as read, with this summary.
  func markTold(in seen: any SeenDiagramStoring) {
    seen.markSeen(now, in: file, summary: ChangeSummary.text(lines))
  }
}
