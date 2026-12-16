import CoreDiagram
import Foundation

/// A diagram as one reader last saw it, the file it was read from, and the last summary of the
/// person's edits that reader was told about it.
struct SeenDiagram: Equatable, Sendable {
  let file: URL
  let diagram: Diagram
  let summary: String?
}
