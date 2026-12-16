import CoreGeometry

/// One straight stretch of a route, for counting how routes lie.
struct Stretch: Equatable, Sendable {
  /// How far two things may pass each other before it counts: room for rounding.
  static let give = 0.5

  let from: Point
  let to: Point

  private var isFlat: Bool {
    abs(to.y - from.y) <= Self.give && abs(to.x - from.x) > Self.give
  }

  private var isUpright: Bool {
    abs(to.x - from.x) <= Self.give && abs(to.y - from.y) > Self.give
  }

  /// The stretches of a path, corner to corner.
  static func stretches(of points: [Point]) -> [Stretch] {
    zip(points, points.dropFirst()).map { start, end in
      Stretch(from: start, to: end)
    }
  }

  /// Whether the stretch runs through the inside of the rectangle. Along its border, or
  /// ending on it, does not count.
  func runs(through rect: Rect) -> Bool {
    let inside = rect.insetBy(horizontal: Self.give, vertical: Self.give)
    guard inside.size.width > 0, inside.size.height > 0 else {
      return false
    }

    let across = to.x - from.x
    let down = to.y - from.y
    let sides = [
      (-across, from.x - inside.minX),
      (across, inside.maxX - from.x),
      (-down, from.y - inside.minY),
      (down, inside.maxY - from.y),
    ]

    var enter = 0.0
    var leave = 1.0
    for (step, room) in sides {
      if step == 0 {
        guard room > 0 else {
          return false
        }
      } else if step < 0 {
        enter = max(enter, room / step)
      } else {
        leave = min(leave, room / step)
      }
    }

    return enter < leave
  }

  /// Whether the two stretches lie on the same line and share more than a point of it. Only
  /// stretches that run straight across or straight down are compared.
  func runs(along other: Stretch) -> Bool {
    if isFlat, other.isFlat, abs(from.y - other.from.y) <= Self.give {
      return Self.shared(from.x, to.x, other.from.x, other.to.x) > 2 * Self.give
    }
    if isUpright, other.isUpright, abs(from.x - other.from.x) <= Self.give {
      return Self.shared(from.y, to.y, other.from.y, other.to.y) > 2 * Self.give
    }

    return false
  }

  /// Whether one stretch runs across and the other down, and each passes through the other
  /// away from its ends. Stretches that only touch do not cross.
  func crosses(_ other: Stretch) -> Bool {
    guard isFlat != other.isFlat, isUpright != other.isUpright else {
      return false
    }
    guard isFlat || isUpright, other.isFlat || other.isUpright else {
      return false
    }

    let flat = isFlat ? self : other
    let upright = isFlat ? other : self
    let column = upright.from.x
    let row = flat.from.y

    return column > min(flat.from.x, flat.to.x) + Self.give
      && column < max(flat.from.x, flat.to.x) - Self.give
      && row > min(upright.from.y, upright.to.y) + Self.give
      && row < max(upright.from.y, upright.to.y) - Self.give
  }

  /// How much of a line two spans of it share; below zero when they are apart.
  private static func shared(
    _ firstStart: Double,
    _ firstEnd: Double,
    _ secondStart: Double,
    _ secondEnd: Double,
  ) -> Double {
    min(max(firstStart, firstEnd), max(secondStart, secondEnd))
      - max(min(firstStart, firstEnd), min(secondStart, secondEnd))
  }
}
