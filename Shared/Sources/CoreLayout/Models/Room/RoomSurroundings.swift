import CoreGeometry

/// What one rectangle finding room is placed against, kept to what lies within its reach: the
/// walls and cards round its anchor, the lines, earlier pins and borders, and the anchor.
struct RoomSurroundings: Sendable {
  /// The walls and the cards: what may not lie under the rectangle, and crowds it when near.
  let blocks: [RoomBox]

  /// The walls with the give taken off: what the rectangle's pin may not pass through.
  let wallInsides: [RoomBox]

  /// The stretches of every line, earlier pin and border, each of them a different owner,
  /// in their owners' order: each lies under the rectangle or crowds it when near. The
  /// anchor's own outline is among them; it never comes within 7.5 of a spot beside the
  /// anchor, so it never crowds one.
  let soft: [RoomStretch]

  /// What the rectangle sits beside and is pinned to.
  let anchor: Rect

  /// The least gap to the anchor that is beside it.
  let nearest: Double

  /// The lane of the rectangle's pin.
  let lane: RouteLane

  init(
    walls: [Rect],
    cards: [Rect],
    soft: [[RoomStretch]],
    anchor: Rect,
    nearest: Double,
    lane: RouteLane,
  ) {
    blocks = (walls + cards).map(RoomBox.init)
    wallInsides = walls.map(RoomBox.inside(of:))
    self.soft = soft.enumerated().flatMap { owner, stretches in
      stretches.map { stretch in
        RoomStretch(from: stretch.from, to: stretch.to, owner: owner)
      }
    }
    self.anchor = anchor
    self.nearest = nearest
    self.lane = lane
  }

  /// Whether a gap between a rectangle and its anchor, the wider of across and down, is
  /// beside it, within the give.
  func isBeside(gap: Double) -> Bool {
    gap >= nearest - RoomMetrics.give
      && gap <= RoomMetrics.farthest + RoomMetrics.give
  }

  /// The rectangle's pin: the straight stretch from its side to its anchor's, by the routes'
  /// own rule; none when the rectangle lies over its anchor.
  func pin(of card: Rect) -> RoomStretch? {
    guard !card.intersects(anchor) else {
      return nil
    }

    let points = Route(from: card, to: anchor, lane: lane).points
    return RoomStretch(from: points[0], to: points[points.count - 1])
  }

  /// What the rectangle costs at a spot beside its anchor, given what lies under it there,
  /// or none when it cannot beat the best so far. Its pin, the dearest part to work out, is
  /// worked out last.
  func cost(
    of card: Rect,
    under: RoomCost,
    toBeat best: RoomCost?,
  ) -> RoomCost? {
    guard let best else {
      return under.with(pinWalls: pinWalls(card))
    }
    guard under < best else {
      return nil
    }

    let cost = under.with(pinWalls: pinWalls(card))
    return cost < best ? cost : nil
  }

  /// Walls the rectangle's pin passes through.
  private func pinWalls(_ card: Rect) -> Int {
    guard let pin = pin(of: card) else {
      return 0
    }

    return wallInsides.count { inside in
      pin.runs(throughInside: inside)
    }
  }
}
