/// What a spot for a rectangle costs, compared tier by tier: walls under it first, then walls
/// its pin passes through, then soft things under it (lines, earlier pins, borders), then the
/// things that crowd it, then how far its gap to the anchor goes past the rise, then its
/// distance from the spot it has today; of two spots that cost the same, the one first in a
/// fixed order.
struct RoomCost: Comparable, Sendable {
  let walls: Int
  let pinWalls: Int
  let soft: Int

  /// The walls, cards, lines, pins and borders nearer than the breathing room that do not
  /// lie under it.
  let crowding: Int

  /// How far its gap to the anchor goes past the rise: every spot within the rise of the
  /// anchor is as near as any other, and beyond it the nearer the better.
  let overRise: Double

  /// The square of the distance from the spot it has today.
  let distance: Double

  /// The spot's place in the fixed order.
  let rank: Int

  /// The same cost with the walls its pin passes through.
  func with(pinWalls: Int) -> RoomCost {
    RoomCost(
      walls: walls,
      pinWalls: pinWalls,
      soft: soft,
      crowding: crowding,
      overRise: overRise,
      distance: distance,
      rank: rank,
    )
  }

  /// Whether the rectangle covers nothing at all and its pin is clean.
  var isClear: Bool {
    walls == 0 && pinWalls == 0 && soft == 0
  }

  /// How far a gap to the anchor goes past the rise.
  static func overRise(gap: Double) -> Double {
    max(gap - RoomMetrics.rise, 0)
  }

  /// Whether the rectangle is clear and nothing crowds it.
  var hasRoom: Bool {
    isClear && crowding == 0
  }

  /// Whether this cost beats every spot with these counts under and near it, whatever the
  /// spot's pin and distance.
  func beats(
    walls: Int,
    soft: Int,
    crowding: Int,
  ) -> Bool {
    if walls != self.walls {
      return walls > self.walls
    }
    guard pinWalls == 0 else {
      return false
    }
    if soft != self.soft {
      return soft > self.soft
    }

    return crowding > self.crowding
  }

  static func < (
    lhs: RoomCost,
    rhs: RoomCost,
  ) -> Bool {
    if lhs.walls != rhs.walls {
      return lhs.walls < rhs.walls
    }
    if lhs.pinWalls != rhs.pinWalls {
      return lhs.pinWalls < rhs.pinWalls
    }
    if lhs.soft != rhs.soft {
      return lhs.soft < rhs.soft
    }
    if lhs.crowding != rhs.crowding {
      return lhs.crowding < rhs.crowding
    }
    if lhs.overRise != rhs.overRise {
      return lhs.overRise < rhs.overRise
    }
    if lhs.distance != rhs.distance {
      return lhs.distance < rhs.distance
    }

    return lhs.rank < rhs.rank
  }
}
