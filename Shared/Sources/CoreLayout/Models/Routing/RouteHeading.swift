import CoreGeometry

/// One of the four ways a stretch runs, and the side of a rectangle that faces that way.
enum RouteHeading: Int, CaseIterable {
  case right
  case bottom
  case left
  case top

  var opposite: RouteHeading {
    switch self {
    case .right: .left
    case .bottom: .top
    case .left: .right
    case .top: .bottom
    }
  }

  var isAcross: Bool {
    self == .right || self == .left
  }

  /// One for a heading towards greater numbers, minus one for the other way.
  private var sign: Double {
    self == .right || self == .bottom ? 1 : -1
  }

  /// The middle of the rectangle's side that faces this way.
  func port(of rect: Rect) -> Point {
    switch self {
    case .right: Point(x: rect.maxX, y: rect.center.y)
    case .bottom: Point(x: rect.center.x, y: rect.maxY)
    case .left: Point(x: rect.minX, y: rect.center.y)
    case .top: Point(x: rect.center.x, y: rect.minY)
    }
  }

  /// The point moved this way by a distance.
  func point(
    _ point: Point,
    movedBy distance: Double,
  ) -> Point {
    isAcross
      ? Point(x: point.x + sign * distance, y: point.y)
      : Point(x: point.x, y: point.y + sign * distance)
  }

  /// How far this way the other rectangle starts beyond the rectangle; none when the other
  /// is not straight out from the side that faces this way.
  func gap(
    from rect: Rect,
    to other: Rect,
  ) -> Double? {
    let isFacing = isAcross
      ? other.minY < rect.maxY && rect.minY < other.maxY
      : other.minX < rect.maxX && rect.minX < other.maxX
    let gap = switch self {
    case .right: other.minX - rect.maxX
    case .bottom: other.minY - rect.maxY
    case .left: rect.minX - other.maxX
    case .top: rect.minY - other.maxY
    }

    return isFacing && gap >= 0 ? gap : nil
  }
}
