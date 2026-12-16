import CoreGeometry

/// Moves routes apart where they lie on one line, so that each can be told from the others.
///
/// Stretches that share a line are put side by side, 16 apart, about where they lay; closer
/// where a side or the room between two rectangles is too small for that. They are put in
/// the order that crosses least: each leaves towards the side it goes on to. Stretches
/// across are moved first, then stretches down, and again while anything moves.
struct RouteSpreader {
  /// The corners of every route.
  private(set) var paths: [[Point]]

  /// The two rectangles each route joins; none for a route that is not moved.
  let ends: [(from: Rect, to: Rect)?]

  /// The rectangles no route is moved into.
  let solids: [Rect]

  mutating func spread() {
    for _ in 0 ..< RouteMetrics.spreadingRounds {
      let hasMovedAcross = spread(isAcross: true)
      let hasMovedDown = spread(isAcross: false)
      guard hasMovedAcross || hasMovedDown else {
        return
      }
    }
  }

  /// Moves apart the stretches that run one way; whether any moved.
  private mutating func spread(isAcross: Bool) -> Bool {
    let stretches = stretches(isAcross: isAcross)
    var hasMoved = false
    for group in Self.groups(of: stretches) {
      let ordered = Self.ordered(group)
      for (stretch, level) in zip(ordered, Self.levels(for: ordered)) {
        guard abs(level - stretch.level) > RouteMetrics.spreadingTolerance else {
          continue
        }

        move(stretch, to: level, isAcross: isAcross)
        hasMoved = true
      }
    }

    paths = paths.map(Self.straightened)
    return hasMoved
  }

  private mutating func move(
    _ stretch: RouteStretch,
    to level: Double,
    isAcross: Bool,
  ) {
    for place in [stretch.start, stretch.start + 1] {
      if isAcross {
        paths[stretch.route][place].y = level
      } else {
        paths[stretch.route][place].x = level
      }
    }
  }

  /// The stretches that lie beside each other, one group for each line they share, in the
  /// order the stretches were given.
  private static func groups(of stretches: [RouteStretch]) -> [[RouteStretch]] {
    var groupOf = Array(stretches.indices)
    for first in stretches.indices {
      for second in stretches.indices.dropFirst(first + 1)
        where groupOf[first] != groupOf[second] && stretches[first].isBeside(stretches[second])
      {
        let joined = groupOf[second]
        for place in groupOf.indices where groupOf[place] == joined {
          groupOf[place] = groupOf[first]
        }
      }
    }

    var groups: [[RouteStretch]] = []
    var placeOfGroup: [Int: Int] = [:]
    for place in stretches.indices {
      if let known = placeOfGroup[groupOf[place]] {
        groups[known].append(stretches[place])
      } else {
        placeOfGroup[groupOf[place]] = groups.count
        groups.append([stretches[place]])
      }
    }

    return groups
  }

  /// The stretches of a group from the lowest level up. Those on one line start in the order
  /// of the side they go on to, and neighbours change places while that makes the routes
  /// cross less.
  private static func ordered(_ group: [RouteStretch]) -> [RouteStretch] {
    func line(of stretch: RouteStretch) -> Double {
      (stretch.level / RouteMetrics.spreadingTolerance).rounded()
    }
    var ordered = group.sorted { first, second in
      (line(of: first), first.lean, first.route, first.start)
        < (line(of: second), second.lean, second.route, second.start)
    }

    for _ in ordered.indices {
      var hasChanged = false
      for place in ordered.indices.dropLast() {
        let lower = ordered[place]
        let upper = ordered[place + 1]
        if upper.crossings(under: lower) < lower.crossings(under: upper) {
          ordered.swapAt(place, place + 1)
          hasChanged = true
        }
      }
      guard hasChanged else {
        break
      }
    }

    return ordered
  }

  /// A level for each stretch of a group in order: side by side about the middle of where
  /// they lay, at the widest gap for which every stretch stays within its limits.
  private static func levels(for ordered: [RouteStretch]) -> [Double] {
    let sum = ordered.reduce(0) { sum, stretch in
      sum + stretch.level
    }
    let middle = sum / Double(ordered.count)
    var levels: [Double] = []
    for share in [1, 0.75, 0.5, 0.25, 0.125, 0] {
      let gap = RouteMetrics.laneGap * share
      levels = self.levels(for: ordered, about: middle, gap: gap)

      let isWithinLimits = zip(ordered, levels).allSatisfy { stretch, level in
        level >= stretch.floor - RouteMetrics.spreadingTolerance
      }
      if isWithinLimits {
        break
      }
    }

    return levels
  }

  private static func levels(
    for ordered: [RouteStretch],
    about middle: Double,
    gap: Double,
  ) -> [Double] {
    let half = Double(ordered.count - 1) / 2
    var levels = ordered.indices.map { place in
      middle + (Double(place) - half) * gap
    }
    for place in ordered.indices {
      let least = place > 0 ? levels[place - 1] + gap : -Double.infinity
      levels[place] = max(levels[place], ordered[place].floor, least)
    }
    for place in ordered.indices.reversed() {
      let most = place + 1 < ordered.count ? levels[place + 1] - gap : Double.infinity
      levels[place] = min(levels[place], ordered[place].ceiling, most)
    }

    return levels
  }

  /// The corners with any that repeat the one before, or lie on a straight stretch between
  /// their neighbours, left out; always at least two.
  private static func straightened(_ path: [Point]) -> [Point] {
    var corners: [Point] = []
    for point in path where corners.last != point {
      let count = corners.count
      let isOnward = count > 1 && Self.isOnward(corners[count - 2], corners[count - 1], point)
      if isOnward {
        corners[count - 1] = point
      } else {
        corners.append(point)
      }
    }

    return corners.count > 1 ? corners : Array(path.prefix(2))
  }

  /// Whether the third point lies straight on from the first two.
  private static func isOnward(
    _ first: Point,
    _ second: Point,
    _ third: Point,
  ) -> Bool {
    let isDown = first.x == second.x && second.x == third.x
      && (second.y - first.y) * (third.y - second.y) > 0
    let isAcross = first.y == second.y && second.y == third.y
      && (second.x - first.x) * (third.x - second.x) > 0

    return isDown || isAcross
  }
}
