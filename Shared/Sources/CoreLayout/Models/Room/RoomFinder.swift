import CoreGeometry

/// One search for the spot beside an anchor that costs least for a rectangle of one size,
/// over the grid, a row at a time, nearest today's spot first. Once the best spot found is
/// clear and nothing crowds it, a row is skipped when none of its spots can be nearer the
/// anchor past the rise, or as near and nearer today's spot; the search stops when the best
/// is within the rise and every row left is farther from today's spot.
struct RoomFinder {
  private let surroundings: RoomSurroundings
  private let size: Size
  private let today: Point
  private let grid: RoomGrid
  private let rows: RoomRows

  /// The gap to the anchor across at each column, and down at each row.
  private let gapsAcross: [Double]
  private let gapsDown: [Double]

  private(set) var best: RoomCost?
  private(set) var bestOrigin: Point

  init(
    surroundings: RoomSurroundings,
    size: Size,
    today: Point,
    best: RoomCost?,
  ) {
    let anchor = surroundings.anchor
    let grid = RoomGrid(anchor: anchor, size: size)

    self.surroundings = surroundings
    self.size = size
    self.today = today
    self.grid = grid
    rows = RoomRows(around: surroundings, lefts: grid.lefts, tops: grid.tops, size: size)
    gapsAcross = grid.lefts.map { left in
      max(anchor.minX - (left + size.width), left - anchor.maxX)
    }
    gapsDown = grid.tops.map { top in
      max(anchor.minY - (top + size.height), top - anchor.maxY)
    }
    self.best = best
    bestOrigin = today
  }

  /// Tries every row, nearest first, until no row left can win.
  mutating func search() {
    for row in grid.rowsOutward(from: today.y) {
      let down = grid.tops[row] - today.y
      if let best, best.hasRoom {
        if best.overRise == 0, down * down > best.distance {
          return
        }
        let least = RoomCost.overRise(gap: gapsDown[row])
        if least > best.overRise || least == best.overRise && down * down > best.distance {
          continue
        }
      }

      scan(row: row, down: down)
    }
  }

  /// Takes each cell of the row that is beside the anchor and beats the best so far.
  private mutating func scan(
    row: Int,
    down: Double,
  ) {
    let under = rows.row(row)
    let gapDown = gapsDown[row]
    var walls = 0
    var soft = 0
    var near = 0
    for column in gapsAcross.indices {
      walls += under.wallChanges[column]
      soft += under.softChanges[column]
      near += under.nearChanges[column]
      let crowding = near - walls - soft
      let gap = max(gapsAcross[column], gapDown)
      guard surroundings.isBeside(gap: gap) else {
        continue
      }
      if let best, best.beats(walls: walls, soft: soft, crowding: crowding) {
        continue
      }

      let across = grid.lefts[column] - today.x
      take(
        column: column,
        row: row,
        under: RoomCost(
          walls: walls,
          pinWalls: 0,
          soft: soft,
          crowding: crowding,
          overRise: RoomCost.overRise(gap: gap),
          distance: across * across + down * down,
          rank: grid.rank(column: column, row: row),
        ),
      )
    }
  }

  /// Takes the cell when, with its pin, it beats the best so far.
  private mutating func take(
    column: Int,
    row: Int,
    under: RoomCost,
  ) {
    if let best, best.hasRoom, under.overRise >= best.overRise, under.distance > best.distance {
      return
    }

    let origin = Point(x: grid.lefts[column], y: grid.tops[row])
    if let cost = surroundings.cost(
      of: Rect(origin: origin, size: size),
      under: under,
      toBeat: best,
    ) {
      best = cost
      bestOrigin = origin
    }
  }
}
