import CoreGeometry

/// Where an item sits on the canvas, and whether a person put it there.
///
/// Auto-layout never moves an item a person placed.
public struct DiagramPosition: Equatable, Hashable, Sendable {
  /// The item's location on the canvas.
  public var point: Point

  /// Whether a person placed the item, rather than auto-layout.
  public var isPlacedByPerson: Bool

  /// Creates a value from every one of its fields.
  public init(
    point: Point,
    isPlacedByPerson: Bool,
  ) {
    self.point = point
    self.isPlacedByPerson = isPlacedByPerson
  }
}
