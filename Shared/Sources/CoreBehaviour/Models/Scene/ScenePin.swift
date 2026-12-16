import CoreGeometry

/// The dashed line from a note to the item it is pinned to.
public struct ScenePin: Equatable, Hashable, Sendable {
  /// Where the line leaves the note's card.
  public var start: Point

  /// Where the line meets the item; the dot sits here.
  public var end: Point

  /// Creates a value from every one of its fields.
  public init(
    start: Point,
    end: Point,
  ) {
    self.start = start
    self.end = end
  }
}
