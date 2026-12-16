import CoreGeometry

/// A thin line a drag shows while the shapes it moves are clicked into line with another
/// shape: a straight stretch along the line they share, in the scene's units.
public struct SceneGuide: Equatable, Hashable, Sendable {
  /// The top or left end of the line.
  public var start: Point

  /// The bottom or right end of the line.
  public var end: Point

  /// Creates a value from its two ends.
  public init(
    start: Point,
    end: Point,
  ) {
    self.start = start
    self.end = end
  }
}
