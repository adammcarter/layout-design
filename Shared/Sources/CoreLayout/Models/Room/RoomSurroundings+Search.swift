import CoreGeometry

extension RoomSurroundings {
  /// The origin that costs least for a rectangle of the given size: the spot it has today
  /// when that is beside its anchor, clear and not crowded, else the best of every spot
  /// beside the anchor on the grid, searched row by row outward from today's spot; today's
  /// spot when none is beside.
  func bestOrigin(
    for size: Size,
    today: Point,
  ) -> Point {
    let best = todayCost(for: size, today: today)
    if best?.hasRoom == true {
      return today
    }

    var finder = RoomFinder(surroundings: self, size: size, today: today, best: best)
    finder.search()
    return finder.bestOrigin
  }

  /// What the rectangle costs at the spot it has today; none when that is not beside its
  /// anchor.
  private func todayCost(
    for size: Size,
    today: Point,
  ) -> RoomCost? {
    let card = Rect(origin: today, size: size)
    let gap = max(
      max(anchor.minX - card.maxX, card.minX - anchor.maxX),
      max(anchor.minY - card.maxY, card.minY - anchor.maxY),
    )
    guard isBeside(gap: gap) else {
      return nil
    }

    let under = RoomRows(around: self, lefts: [today.x], tops: [today.y], size: size).row(0)
    return cost(
      of: card,
      under: RoomCost(
        walls: under.wallChanges[0],
        pinWalls: 0,
        soft: under.softChanges[0],
        crowding: under.nearChanges[0] - under.wallChanges[0] - under.softChanges[0],
        overRise: RoomCost.overRise(gap: gap),
        distance: 0,
        rank: 0,
      ),
      toBeat: nil,
    )
  }
}
