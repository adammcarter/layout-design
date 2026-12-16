/// Which one a route is, of the routes that join the same two rectangles, so that they run
/// side by side and not on top of each other.
public struct RouteLane: Equatable, Hashable, Sendable {
  /// The lane of a route that shares its two rectangles with no other.
  public static let only = RouteLane(
    index: 0,
    count: 1,
  )

  /// The route's place among them, from zero.
  public var index: Int

  /// How many routes join the same two rectangles.
  public var count: Int

  /// Creates a value from every one of its fields.
  public init(
    index: Int,
    count: Int,
  ) {
    self.index = index
    self.count = count
  }
}
