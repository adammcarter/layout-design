/// The routes of a set of links between rectangles, worked out together.
public struct Routing: Equatable, Hashable, Sendable {
  /// Each link's route, in the order the links were given.
  public var routes: [Route]

  /// Creates a value from every one of its fields.
  public init(routes: [Route]) {
    self.routes = routes
  }
}
