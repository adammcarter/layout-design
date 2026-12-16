import CoreDiagram
import Foundation

/// Keeps, for one reader, each diagram as that reader last saw it.
///
/// The tool server, the prompt hook and the watcher of one reader share it, each in its own
/// process, so every write replaces a whole file atomically. Keeping a seen copy is best
/// effort: a copy that could not be written leaves the older one, so a change is told again,
/// never lost.
protocol SeenDiagramStoring: Sendable {
  /// The diagram this reader last saw in the file, or nil when it has not seen it.
  func seenDiagram(for file: URL) -> SeenDiagram?

  /// Records the diagram as the one this reader last saw in the file. A summary is the one
  /// just told; nil keeps the last one told.
  func markSeen(
    _ diagram: Diagram,
    in file: URL,
    summary: String?,
  )

  /// Marks the diagram in the file closed, keeping its seen copy: it leaves `seenFiles()`, so
  /// the hook and the watcher tell nothing about it, until it is reopened. Marking it seen
  /// keeps it closed. A diagram not seen stays unseen.
  func close(_ file: URL)

  /// Marks the diagram in the file open again, back in `seenFiles()`.
  func reopen(_ file: URL)

  /// Whether the diagram in the file was seen and then closed.
  func isClosed(_ file: URL) -> Bool

  /// Forgets every diagram this reader has seen.
  func forgetAll()

  /// The file of every diagram this reader has seen and not closed, sorted by path.
  func seenFiles() -> [URL]
}
