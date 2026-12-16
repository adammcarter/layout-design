import CoreDiagram

/// What Copy and Cut take from a diagram, to be pasted into this one or another: a diagram of its
/// own holding only the copied shapes, connectors, notes and figures, each shape, note and figure
/// at the place it was drawn at when copied. Being a diagram, it keeps every rule a diagram keeps,
/// so everything it points at is in it: a shape whose frame was not copied has no container, and a
/// note whose item was not copied is free.
public struct DiagramFragment: Equatable, Sendable {
  /// How far across and down the first paste of a fragment lands from where it was copied;
  /// each paste after it lands that much further on.
  public static let pasteOffset: Double = 20

  /// The copied items, as a diagram of their own.
  public let diagram: Diagram

  /// The fragment holding the diagram's items, as read back from the pasteboard.
  public init(_ diagram: Diagram) {
    self.diagram = diagram
  }
}
