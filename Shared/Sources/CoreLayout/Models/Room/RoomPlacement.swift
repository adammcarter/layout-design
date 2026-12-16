import CoreGeometry

/// The rectangles placed so far by one search, in order: each a card for the later ones and
/// its pin a line, and how high each stack reaches at its stack spots.
struct RoomPlacement {
  private(set) var cards: [Rect] = []
  private(set) var pins: [RoomStretch] = []

  /// The top of the highest rectangle of each stack that sits at its own stack spot.
  private var stackTops: [Int: Double] = [:]

  /// The spot the request has today: the one it would like when it says one; else its left
  /// edge on its anchor's, its bottom 24 above the anchor, or 8 above the highest earlier
  /// rectangle of its stack that sits at its own spot.
  func stackSpot(for request: RoomRequest) -> Point {
    if let preference = request.preference {
      return preference.origin
    }

    let bottom = stackTops[request.stack].map { top in
      top - RoomMetrics.stackGap
    } ?? (request.anchor.minY - RoomMetrics.rise)

    return Point(x: request.anchor.minX, y: bottom - request.size.height)
  }

  /// Records a rectangle placed at an origin, with the spot it had today and its pin.
  mutating func add(
    _ card: Rect,
    stack: Int,
    stackSpot: Point,
    pin: RoomStretch?,
  ) {
    cards.append(card)
    if let pin {
      pins.append(pin)
    }

    let isAtStackSpot = abs(card.minX - stackSpot.x) <= RoomMetrics.give
      && abs(card.minY - stackSpot.y) <= RoomMetrics.give
    if isAtStackSpot {
      stackTops[stack] = min(stackTops[stack] ?? card.minY, card.minY)
    }
  }
}
