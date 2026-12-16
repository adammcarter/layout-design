import CoreGeometry

extension RouteSpreader {
  /// Every stretch that runs across, or every one that runs down, of the routes that may
  /// be moved, in the order of their routes.
  func stretches(isAcross: Bool) -> [RouteStretch] {
    paths.indices.flatMap { route in
      paths[route].indices.dropLast().compactMap { start in
        stretch(of: route, from: start, isAcross: isAcross)
      }
    }
  }

  private func stretch(
    of route: Int,
    from start: Int,
    isAcross: Bool,
  ) -> RouteStretch? {
    let path = paths[route]
    let level = Self.level(of: path[start], isAcross: isAcross)
    let from = Self.level(of: path[start], isAcross: !isAcross)
    let to = Self.level(of: path[start + 1], isAcross: !isAcross)
    guard
      let ends = ends[route],
      level == Self.level(of: path[start + 1], isAcross: isAcross),
      from != to
    else {
      return nil
    }

    var limits = walls(beside: level, from: min(from, to), to: max(from, to), isAcross: isAcross)
    var turns: [RouteStretch.Turn] = []
    if start > 0 {
      let side = Self.level(of: path[start - 1], isAcross: isAcross) - level
      turns.append(RouteStretch.Turn(place: from, side: side))
    } else {
      limits = Self.limits(limits, on: ends.from, at: level, isAcross: isAcross)
    }
    if start + 2 < path.count {
      let side = Self.level(of: path[start + 2], isAcross: isAcross) - level
      turns.append(RouteStretch.Turn(place: to, side: side))
    } else {
      limits = Self.limits(limits, on: ends.to, at: level, isAcross: isAcross)
    }

    return RouteStretch(
      route: route,
      start: start,
      level: level,
      low: min(from, to),
      high: max(from, to),
      floor: limits.floor,
      ceiling: limits.ceiling,
      turns: turns,
    )
  }

  /// How far a stretch may move before it comes too close to a rectangle beside it. Where
  /// two rectangles leave less room than that, it runs half way between them.
  private func walls(
    beside level: Double,
    from low: Double,
    to high: Double,
    isAcross: Bool,
  ) -> (floor: Double, ceiling: Double) {
    var lowWall = -Double.infinity
    var highWall = Double.infinity
    for solid in solids {
      let along = Self.span(of: solid, isAcross: !isAcross)
      guard along.low < high - RouteMetrics.sharedLength / 2,
            low + RouteMetrics.sharedLength / 2 < along.high
      else {
        continue
      }

      let side = Self.span(of: solid, isAcross: isAcross)
      if side.high <= level + RouteMetrics.sharedLength / 2 {
        lowWall = max(lowWall, side.high)
      } else if side.low >= level - RouteMetrics.sharedLength / 2 {
        highWall = min(highWall, side.low)
      }
    }

    let floor = lowWall + RouteMetrics.lineClearance
    let ceiling = highWall - RouteMetrics.lineClearance
    let middle = (lowWall + highWall) / 2
    return floor <= ceiling ? (floor: floor, ceiling: ceiling) : (floor: middle, ceiling: middle)
  }

  /// The limits kept to the side of a rectangle the stretch ends on, clear of its corners.
  /// Where the two leave no room, the stretch stays as near where it is as the side allows.
  private static func limits(
    _ limits: (floor: Double, ceiling: Double),
    on rect: Rect,
    at level: Double,
    isAcross: Bool,
  ) -> (floor: Double, ceiling: Double) {
    let side = span(of: rect, isAcross: isAcross)
    let middle = (side.low + side.high) / 2
    let low = min(side.low + RouteMetrics.cornerClearance, middle)
    let high = max(side.high - RouteMetrics.cornerClearance, middle)

    let floor = max(limits.floor, low)
    let ceiling = min(limits.ceiling, high)
    let held = min(max(level, low), high)
    return floor <= ceiling ? (floor: floor, ceiling: ceiling) : (floor: held, ceiling: held)
  }

  /// A point's level as a stretch that runs across sees it (how far down), or as one that
  /// runs down sees it (how far across).
  private static func level(
    of point: Point,
    isAcross: Bool,
  ) -> Double {
    isAcross ? point.y : point.x
  }

  /// The levels a rectangle covers, as a stretch that runs across or one that runs down
  /// sees them.
  private static func span(
    of rect: Rect,
    isAcross: Bool,
  ) -> (low: Double, high: Double) {
    isAcross ? (low: rect.minY, high: rect.maxY) : (low: rect.minX, high: rect.maxX)
  }
}
