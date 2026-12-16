import CoreGeometry

/// What lies under a rectangle of one size at the spots of a grid, and what crowds it there, a
/// row at a time, each row worked out when first asked for. Which blocks of cells each wall,
/// card, line, pin and border lies under or comes near is worked out once; a line, pin or
/// border's blocks do not overlap, so a row counts each of them once.
struct RoomRows {
  /// How far the rectangle's inside, and its reach for lines, pins and borders, go at each
  /// place.
  private let inside: RoomAxes
  private let around: RoomAxes

  /// Whether the rectangle has an inside for anything to lie under.
  private let hasInside: Bool

  /// The blocks of cells under each wall and card.
  private let hard: [RoomPiece]

  /// The blocks of cells under each line, pin and border, none of one owner overlapping.
  private var soft: [RoomPiece] = []

  /// The blocks of cells near each wall, card, line, pin and border, those under it
  /// included: a thing crowds the cells it is near and not under.
  private var near: [RoomPiece]

  /// Slanted stretches that are the only stretch of their owner, checked a row at a time.
  private var slanted: [RoomStretch] = []

  init(
    around surroundings: RoomSurroundings,
    lefts: [Double],
    tops: [Double],
    size: Size,
  ) {
    let inside = RoomAxes(lefts: lefts, tops: tops, size: size, reach: .inside)
    let near = RoomAxes(lefts: lefts, tops: tops, size: size, reach: .near)
    let blocks = surroundings.blocks.map(inside.piece(of:)).filter { !$0.isEmpty }

    self.inside = inside
    around = RoomAxes(lefts: lefts, tops: tops, size: size, reach: .around)
    hasInside = RoomBox.inside(of: Rect(origin: .zero, size: size)).hasArea
    hard = blocks
    self.near = surroundings.blocks.map(near.piece(of:)).filter { !$0.isEmpty }
    for owner in Self.owners(of: surroundings.soft) {
      add(owner)
    }
  }

  /// What lies under the rectangle along a row, and what comes near it, as changes from
  /// column to column.
  func row(_ row: Int) -> RoomRow {
    let count = inside.columns.count + 1
    var walls = Array(repeating: 0, count: count)
    var soft = Array(repeating: 0, count: count)
    var near = Array(repeating: 0, count: count)
    Self.mark(hard, row: row, by: 1, in: &walls)
    Self.mark(self.soft, row: row, by: 1, in: &soft)
    Self.mark(self.near, row: row, by: 1, in: &near)

    for stretch in slanted {
      if hasInside {
        Self.mark(Self.slantedRuns(of: stretch, row: row, axes: inside), by: 1, in: &soft)
      }
      Self.mark(Self.slantedRuns(of: stretch, row: row, axes: around), by: 1, in: &near)
    }

    return RoomRow(wallChanges: walls, softChanges: soft, nearChanges: near)
  }

  /// Takes in one line, pin or border: the cells it lies under and the cells it comes near.
  private mutating func add(_ owner: [RoomStretch]) {
    if owner.count == 1, let stretch = owner.first, Self.isSlanted(stretch) {
      slanted.append(stretch)
      return
    }

    if hasInside {
      soft += Self.blocks(of: owner, axes: inside)
    }
    near += Self.blocks(of: owner, axes: around)
  }

  /// Adds the amount at the first column of each block that reaches the row, and takes it
  /// off after the last.
  private static func mark(
    _ pieces: [RoomPiece],
    row: Int,
    by amount: Int,
    in changes: inout [Int],
  ) {
    for piece in pieces where piece.holds(row: row) {
      changes[piece.firstColumn] += amount
      changes[piece.endColumn] -= amount
    }
  }

  /// Adds the amount at the first column of each run, and takes it off after the last.
  private static func mark(
    _ runs: [Range<Int>],
    by amount: Int,
    in changes: inout [Int],
  ) {
    for run in runs {
      changes[run.lowerBound] += amount
      changes[run.upperBound] -= amount
    }
  }
}
