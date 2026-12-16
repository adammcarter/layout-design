import CoreGeometry

/// A path of straight stretches from one rectangle to another, and where its label sits.
public struct Route: Equatable, Hashable, Sendable {
  /// The corners of the path from its start to its end; always at least two.
  public var points: [Point]

  /// The spot a label is centred on.
  public var labelPoint: Point

  /// Creates a value from every one of its fields.
  public init(
    points: [Point],
    labelPoint: Point,
  ) {
    self.points = points
    self.labelPoint = labelPoint
  }
}
