import CoreDiagram

/// What an update of a diagram file did: the diagram it started from and the one it ended with.
public struct DiagramFileUpdate: Equatable, Sendable {
  /// The diagram read from the file, or the one given to start a new file from.
  public let before: Diagram

  /// The diagram the change gave back; the file holds it unless it equals `before`.
  public let after: Diagram

  /// Creates a value from the diagram before and after the change.
  public init(
    before: Diagram,
    after: Diagram,
  ) {
    self.before = before
    self.after = after
  }
}
