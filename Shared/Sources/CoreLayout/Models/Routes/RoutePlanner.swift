import CoreGeometry

/// Works out a route's corners.
///
/// Every route is worked out in one fixed direction (left to right, top to bottom, inside to
/// outside) and turned round when it was asked for the other way, so a route and its reverse
/// lie on the same line.
struct RoutePlanner {
  private enum Side: CaseIterable {
    case right
    case bottom
    case left
    case top
  }

  /// The lane's place among the routes that share its rectangles, kept in range.
  private let index: Int

  /// How many routes share the lane's rectangles; at least one.
  private let count: Int

  /// How far to the side of a lone route the lane runs.
  private let shift: Double

  init(lane: RouteLane) {
    let count = max(lane.count, 1)

    self.count = count
    index = min(max(lane.index, 0), count - 1)
    shift = (Double(index) - Double(count - 1) / 2) * RouteMetrics.laneGap
  }

  func route(
    from start: Rect,
    to end: Rect,
  ) -> Route {
    let gapAcross = max(end.minX - start.maxX, start.minX - end.maxX)
    let gapDown = max(end.minY - start.maxY, start.minY - end.maxY)
    let isApart = gapAcross >= 0 || gapDown >= 0

    if !isApart, Self.holds(end, start) {
      return route(through: outward(from: start, to: end), isReversed: false)
    }
    if !isApart, Self.holds(start, end) {
      return route(through: outward(from: end, to: start), isReversed: true)
    }

    let isAcross = isApart
      ? gapAcross >= gapDown
      : abs(end.center.x - start.center.x) >= abs(end.center.y - start.center.y)
    let isStartFirst = isAcross
      ? start.center.x <= end.center.x
      : start.center.y <= end.center.y
    let corners = stepped(
      from: isStartFirst ? start : end,
      to: isStartFirst ? end : start,
      isAcross: isAcross,
    )

    return route(through: corners, isReversed: !isStartFirst)
  }

  func loop(on rect: Rect) -> Route {
    let growth = Double(index) * RouteMetrics.laneGap
    let reach = RouteMetrics.loopReach + growth
    let insetAcross = min(RouteMetrics.loopInset + growth, rect.size.width / 2)
    let insetDown = min(RouteMetrics.loopInset + growth, rect.size.height / 2)
    let corners = [
      Point(x: rect.maxX - insetAcross, y: rect.minY),
      Point(x: rect.maxX - insetAcross, y: rect.minY - reach),
      Point(x: rect.maxX + reach, y: rect.minY - reach),
      Point(x: rect.maxX + reach, y: rect.minY + insetDown),
      Point(x: rect.maxX, y: rect.minY + insetDown),
    ]

    return route(through: corners, isReversed: false)
  }

  /// The routes with one corner between two rectangles: out of a side of one, as far as the
  /// middle of the other, and straight in to it. One leaves the first rectangle across and
  /// one leaves it down; each only where the other rectangle's middle lies clear beyond the
  /// side it leaves.
  func cornered(
    from start: Rect,
    to end: Rect,
  ) -> [Route] {
    [
      corner(across: start, into: end, isReversed: false),
      corner(across: end, into: start, isReversed: true),
    ].compactMap(\.self)
  }

  /// Out of the left or right side of one rectangle, across to the middle of the other, and
  /// down or up into it.
  private func corner(
    across first: Rect,
    into second: Rect,
    isReversed: Bool,
  ) -> Route? {
    let reach = RouteMetrics.cornerReach
    let level = first.center.y
    let turn = second.center.x
    guard turn >= first.maxX + reach || turn <= first.minX - reach else {
      return nil
    }
    guard level <= second.minY - reach || level >= second.maxY + reach else {
      return nil
    }

    return route(
      through: [
        Point(x: turn > first.maxX ? first.maxX : first.minX, y: level),
        Point(x: turn, y: level),
        Point(x: turn, y: level < second.minY ? second.minY : second.maxY),
      ],
      isReversed: isReversed,
    )
  }

  /// From the first rectangle's far side to the second's near side. Where enough of the two
  /// sides face each other, one straight stretch through the middle of that part; else out
  /// from the middle of one side, across half way, and in to the middle of the other. Lanes
  /// bend at different places so that they never cross.
  private func stepped(
    from first: Rect,
    to second: Rect,
    isAcross: Bool,
  ) -> [Point] {
    let startAlong = isAcross ? first.maxX : first.maxY
    let endAlong = isAcross ? second.minX : second.minY
    let startAside = aside(of: first, isAcross: isAcross)
    let endAside = aside(of: second, isAcross: isAcross)

    func point(
      _ along: Double,
      _ aside: Double,
    ) -> Point {
      isAcross ? Point(x: along, y: aside) : Point(x: aside, y: along)
    }

    if let facing = facingAside(of: first, and: second, isAcross: isAcross) {
      return [point(startAlong, facing), point(endAlong, facing)]
    }

    guard abs(endAside - startAside) >= RouteMetrics.straightTolerance else {
      return [point(startAlong, startAside), point(endAlong, startAside)]
    }

    let turn = endAside > startAside ? 1.0 : -1.0
    let halfWay = (startAlong + endAlong) / 2 - shift * turn
    let bend = min(max(halfWay, min(startAlong, endAlong)), max(startAlong, endAlong))

    return [
      point(startAlong, startAside),
      point(bend, startAside),
      point(bend, endAside),
      point(endAlong, endAside),
    ]
  }

  /// Where a straight stretch runs between two sides: the middle of the part of them that
  /// faces each other, moved by the lane's shift; none when that part, kept clear of its
  /// ends, has no room for every lane side by side.
  private func facingAside(
    of first: Rect,
    and second: Rect,
    isAcross: Bool,
  ) -> Double? {
    let low = (isAcross ? max(first.minY, second.minY) : max(first.minX, second.minX))
      + RouteMetrics.cornerClearance
    let high = (isAcross ? min(first.maxY, second.maxY) : min(first.maxX, second.maxX))
      - RouteMetrics.cornerClearance
    guard high - low >= Double(count - 1) * RouteMetrics.laneGap else {
      return nil
    }

    return (low + high) / 2 + shift
  }

  /// From the inner rectangle's side straight out to the same side of the outer one, on the
  /// side where the two are closest.
  private func outward(
    from inner: Rect,
    to outer: Rect,
  ) -> [Point] {
    let rooms: [(side: Side, room: Double)] = [
      (.right, outer.maxX - inner.maxX),
      (.bottom, outer.maxY - inner.maxY),
      (.left, inner.minX - outer.minX),
      (.top, inner.minY - outer.minY),
    ]
    let nearest = rooms.min { first, second in
      first.room < second.room
    }
    let across = aside(of: inner, isAcross: true)
    let down = aside(of: inner, isAcross: false)

    switch nearest?.side ?? .right {
    case .right:
      return [Point(x: inner.maxX, y: across), Point(x: outer.maxX, y: across)]
    case .bottom:
      return [Point(x: down, y: inner.maxY), Point(x: down, y: outer.maxY)]
    case .left:
      return [Point(x: inner.minX, y: across), Point(x: outer.minX, y: across)]
    case .top:
      return [Point(x: down, y: inner.minY), Point(x: down, y: outer.minY)]
    }
  }

  /// Where along a side a route meets it: the middle, moved by the lane's shift but kept
  /// clear of the corners.
  private func aside(
    of rect: Rect,
    isAcross: Bool,
  ) -> Double {
    let middle = isAcross ? rect.center.y : rect.center.x
    let half = (isAcross ? rect.size.height : rect.size.width) / 2
    let room = max(half - RouteMetrics.cornerClearance, 0)

    return middle + min(max(shift, -room), room)
  }

  /// The route along the corners given, with its label on its longest stretch.
  func route(along corners: [Point]) -> Route {
    route(through: corners, isReversed: false)
  }

  private func route(
    through corners: [Point],
    isReversed: Bool,
  ) -> Route {
    let points = Self.withoutRepeats(corners)

    return Route(
      points: isReversed ? points.reversed() : points,
      labelPoint: labelPoint(on: points),
    )
  }

  /// A spot on the longest stretch, the first one when several are as long: its middle for
  /// a lone route, and a different spot for each lane.
  private func labelPoint(on points: [Point]) -> Point {
    var longest = (from: points[0], to: points[1])
    var longestLength = -1.0
    for (from, to) in zip(points, points.dropFirst()) {
      let length = abs(to.x - from.x) + abs(to.y - from.y)
      if length > longestLength {
        longest = (from: from, to: to)
        longestLength = length
      }
    }

    let step = Double(index + 1)
    let steps = Double(count + 1)
    return Point(
      x: longest.from.x + (longest.to.x - longest.from.x) * step / steps,
      y: longest.from.y + (longest.to.y - longest.from.y) * step / steps,
    )
  }

  /// Whether the inner rectangle lies wholly within the outer one.
  private static func holds(
    _ outer: Rect,
    _ inner: Rect,
  ) -> Bool {
    outer.minX <= inner.minX && inner.maxX <= outer.maxX
      && outer.minY <= inner.minY && inner.maxY <= outer.maxY
  }

  /// The corners with any that repeat the one before removed, keeping at least two.
  private static func withoutRepeats(_ corners: [Point]) -> [Point] {
    var points: [Point] = []
    for corner in corners where points.last != corner {
      points.append(corner)
    }

    return points.count > 1 ? points : [corners[0], corners[0]]
  }
}
