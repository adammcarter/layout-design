import CoreDiagram
import Testing

/// A named batch of edits made on `EditSample.diagram()`, for tests that take each batch in
/// turn.
struct EditBatch: Sendable, CustomTestStringConvertible {
  let testDescription: String
  let makeEdits: @Sendable () throws -> [DiagramEdit]
}
