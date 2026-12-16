/// A location in a two-dimensional plane.
public struct Point: Equatable, Hashable, Sendable {
  /// The point at x 0, y 0.
  public static let zero = Point(
    x: 0,
    y: 0,
  )

  /// The horizontal coordinate.
  public var x: Double

  /// The vertical coordinate.
  public var y: Double

  /// Creates a point from its two coordinates.
  public init(
    x: Double,
    y: Double,
  ) {
    self.x = x
    self.y = y
  }
}
