import CoreDiagram
import CoreGeometry

/// An arrowhead the drawing layer draws: a triangle from its tip back to two corners.
public struct SceneHead: Equatable, Hashable, Sendable {
  /// Whether the head is filled or open.
  public var head: ConnectorHead

  /// The point of the head, on the outline of the shape it points at.
  public var tip: Point

  /// The back corner on the left, seen travelling towards the tip.
  public var leftCorner: Point

  /// The back corner on the right, seen travelling towards the tip.
  public var rightCorner: Point

  /// Creates a value from every one of its fields.
  public init(
    head: ConnectorHead,
    tip: Point,
    leftCorner: Point,
    rightCorner: Point,
  ) {
    self.head = head
    self.tip = tip
    self.leftCorner = leftCorner
    self.rightCorner = rightCorner
  }
}
