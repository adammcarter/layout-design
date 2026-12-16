import CoreDiagram
import CoreGeometry

/// The round dot the one selected shape shows just outside the side the diagram flows
/// towards, pressed and dragged to draw an arrow from the shape. It is described without a
/// zoom: the middle of that side and the side itself. Its centre stands out from the side by
/// a distance on screen, which the painter and the session each turn into the scene's units.
public struct SceneLinkDot: Equatable, Hashable, Sendable {
  /// The shape an arrow drawn from the dot starts at.
  public var shape: ItemIdentifier

  /// The middle of the side the dot stands out from, on the shape's frame.
  public var anchor: Point

  /// The side the dot stands out from: `.right` or `.bottom`.
  public var side: HandleEdge

  /// Creates a value from every one of its fields.
  public init(
    shape: ItemIdentifier,
    anchor: Point,
    side: HandleEdge,
  ) {
    self.shape = shape
    self.anchor = anchor
    self.side = side
  }

  /// The dot's centre: the anchor moved straight out from the side by the distance, in the
  /// scene's units.
  public func centre(outBy distance: Double) -> Point {
    Point(x: anchor.x + side.across * distance, y: anchor.y + side.down * distance)
  }
}
