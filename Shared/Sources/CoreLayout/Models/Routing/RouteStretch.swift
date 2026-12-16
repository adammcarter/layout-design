/// One straight stretch of a route, as the spreading of routes sees it: where it lies, how
/// far it may move, and which way its route goes on from each end.
///
/// A stretch that runs across lies at a level down the page and may move up or down; one
/// that runs down lies at a level across it and may move left or right.
struct RouteStretch {
  /// Where a route goes on from an end of a stretch: the place along the stretch, and how
  /// far to the side it goes (below zero towards lower levels).
  struct Turn {
    let place: Double
    let side: Double
  }

  /// The place of the stretch's route in the list of routes.
  let route: Int

  /// The place in its route of the point the stretch starts at.
  let start: Int

  let level: Double

  /// Where the stretch starts and ends along its own line, the lower number first.
  let low: Double
  let high: Double

  /// The lowest and highest level the stretch may move to.
  let floor: Double
  let ceiling: Double

  /// Where its route goes on from its ends; an end on a rectangle has none.
  let turns: [Turn]

  /// How far to the side its route goes on from its ends, added up: stretches on one line
  /// start in this order, so each leaves towards its own side.
  var lean: Double {
    turns.reduce(0) { sum, turn in
      sum + turn.side
    }
  }

  /// Whether the two are close enough to be moved apart together: they share a length of
  /// line, at levels no further apart than routes keep from each other.
  func isBeside(_ other: RouteStretch) -> Bool {
    min(high, other.high) - max(low, other.low) > RouteMetrics.sharedLength
      && abs(level - other.level) <= RouteMetrics.laneGap + RouteMetrics.spreadingTolerance
  }

  /// How many times the two routes cross where these stretches meet, with this one at the
  /// lower level: each turn of one towards the other, part way along the other.
  func crossings(under other: RouteStretch) -> Int {
    let towardsOther = turns.count { turn in
      turn.side > 0 && other.holds(turn.place)
    }
    let towardsThis = other.turns.count { turn in
      turn.side < 0 && holds(turn.place)
    }

    return towardsOther + towardsThis
  }

  /// Whether a place lies along the stretch, away from its ends.
  private func holds(_ place: Double) -> Bool {
    low + RouteMetrics.spreadingTolerance < place && place < high - RouteMetrics.spreadingTolerance
  }
}
