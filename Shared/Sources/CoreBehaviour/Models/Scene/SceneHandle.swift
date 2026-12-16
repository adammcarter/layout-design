import CoreGeometry

/// One of the small squares a selected box shows at its corners and side middles, pressed
/// and dragged to resize it.
public struct SceneHandle: Equatable, Hashable, Sendable {
  /// Which corner or side middle it sits on.
  public var edge: HandleEdge

  /// Where it sits, in the scene's units, on the box's frame.
  public var point: Point

  /// Creates a value from every one of its fields.
  public init(
    edge: HandleEdge,
    point: Point,
  ) {
    self.edge = edge
    self.point = point
  }
}
