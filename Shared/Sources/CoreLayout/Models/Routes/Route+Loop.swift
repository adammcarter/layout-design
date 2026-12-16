import CoreGeometry

public extension Route {
  /// A route that leaves a rectangle by its top and comes back in by its right side, round
  /// the top-right corner.
  init(
    loopingOn rect: Rect,
    lane: RouteLane = .only,
  ) {
    self = RoutePlanner(lane: lane).loop(on: rect)
  }
}
