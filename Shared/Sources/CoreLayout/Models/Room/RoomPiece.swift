/// A block of cells of the grid of spots: the rows and columns at which something lies under
/// the rectangle, each from the first to before the last.
struct RoomPiece: Sendable {
  let firstRow: Int
  let endRow: Int
  let firstColumn: Int
  let endColumn: Int

  init(
    rows: Range<Int>,
    columns: Range<Int>,
  ) {
    firstRow = rows.lowerBound
    endRow = rows.upperBound
    firstColumn = columns.lowerBound
    endColumn = columns.upperBound
  }

  var isEmpty: Bool {
    firstRow >= endRow || firstColumn >= endColumn
  }

  var columns: Range<Int> {
    firstColumn ..< endColumn
  }

  /// Whether the block reaches the row.
  func holds(row: Int) -> Bool {
    firstRow <= row && row < endRow
  }
}
