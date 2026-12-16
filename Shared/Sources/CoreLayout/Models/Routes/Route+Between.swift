import CoreGeometry

public extension Route {
  /// The route between two rectangles: one straight stretch where their sides face each
  /// other, else right-angle stretches from the middle of one side to the middle of the
  /// side facing it.
  ///
  /// Rectangles apart from each other are joined across the wider gap; one inside the other
  /// is joined to the outer one's nearest side. The route and its reverse lie on the same
  /// line. Nothing is steered round other rectangles.
  init(
    from start: Rect,
    to end: Rect,
    lane: RouteLane = .only,
  ) {
    self = RoutePlanner(lane: lane).route(from: start, to: end)
  }
}
