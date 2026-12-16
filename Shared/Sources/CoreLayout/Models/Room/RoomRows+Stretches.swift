import CoreGeometry

extension RoomRows {
  /// The cells at which the stretch passes through the rectangle's inside, as blocks. A
  /// straight stretch's cells are a block along its own span: across, which columns depends
  /// only on where across the rectangle is, and which rows only on where down; a slanted
  /// stretch's are found cell by cell.
  static func pieces(
    of stretch: RoomStretch,
    rows: RoomAxis,
    columns: RoomAxis,
  ) -> [RoomPiece] {
    let bounds = stretch.bounds
    let rowSpan = rows.span(from: bounds.minY, to: bounds.maxY)
    let columnSpan = columns.span(from: bounds.minX, to: bounds.maxX)
    guard !rowSpan.isEmpty, !columnSpan.isEmpty else {
      return []
    }

    if stretch.from.y == stretch.to.y {
      let level = stretch.from.y
      return straightRuns(over: columnSpan) { column in
        stretch.runs(
          throughInside: RoomBox(
            minX: columns.insideStart(at: column),
            minY: level - RoomMetrics.strip,
            maxX: columns.insideEnd(at: column),
            maxY: level + RoomMetrics.strip,
            hasArea: true,
          ),
        )
      }.map { run in
        RoomPiece(rows: rowSpan, columns: run)
      }
    }

    if stretch.from.x == stretch.to.x {
      let line = stretch.from.x
      return straightRuns(over: rowSpan) { row in
        stretch.runs(
          throughInside: RoomBox(
            minX: line - RoomMetrics.strip,
            minY: rows.insideStart(at: row),
            maxX: line + RoomMetrics.strip,
            maxY: rows.insideEnd(at: row),
            hasArea: true,
          ),
        )
      }.map { run in
        RoomPiece(rows: run, columns: columnSpan)
      }
    }

    return slantedPieces(of: stretch, rows: rowSpan, columns: columnSpan, axes: (rows, columns))
  }

  /// A slanted stretch's cells, checked one by one, as blocks one row high.
  static func slantedPieces(
    of stretch: RoomStretch,
    rows rowSpan: Range<Int>,
    columns columnSpan: Range<Int>,
    axes: (rows: RoomAxis, columns: RoomAxis),
  ) -> [RoomPiece] {
    rowSpan.flatMap { row in
      runs(over: columnSpan) { column in
        stretch.runs(
          throughInside: RoomBox(
            minX: axes.columns.insideStart(at: column),
            minY: axes.rows.insideStart(at: row),
            maxX: axes.columns.insideEnd(at: column),
            maxY: axes.rows.insideEnd(at: row),
            hasArea: true,
          ),
        )
      }.map { run in
        RoomPiece(rows: row ..< row + 1, columns: run)
      }
    }
  }

  /// The columns of a row at which a slanted stretch passes through the rectangle's reach:
  /// those its stretch within the row's heights reaches, less any at either end it misses.
  static func slantedRuns(
    of stretch: RoomStretch,
    row: Int,
    axes: RoomAxes,
  ) -> [Range<Int>] {
    let columns = axes.columns
    let top = axes.rows.insideStart(at: row)
    let bottom = axes.rows.insideEnd(at: row)
    let down = stretch.to.y - stretch.from.y
    guard stretch.bounds.maxY > top, stretch.bounds.minY < bottom, down != 0 else {
      return []
    }

    let first = (top - stretch.from.y) / down
    let second = (bottom - stretch.from.y) / down
    let enter = max(0, min(first, second))
    let leave = min(1, max(first, second))
    guard enter < leave else {
      return []
    }

    let across = stretch.to.x - stretch.from.x
    let ends = [stretch.from.x + across * enter, stretch.from.x + across * leave]
    let span = columns.span(from: ends.min() ?? 0, to: ends.max() ?? 0)
    let wider = max(span.lowerBound - 1, 0) ..< min(span.upperBound + 1, columns.count)
    let heights = RoomBox(minX: 0, minY: top, maxX: 0, maxY: bottom, hasArea: true)

    return straightRuns(over: wider) { column in
      stretch.runs(throughInside: columns.inside(at: column, across: heights))
    }
  }

  /// The run of places within the span at which a straight stretch passes through the
  /// rectangle's inside: the span less the places at either end it misses, once its middle
  /// is found inside; else each place checked.
  private static func straightRuns(
    over span: Range<Int>,
    isInside: (Int) -> Bool,
  ) -> [Range<Int>] {
    guard span.count > 2, isInside((span.lowerBound + span.upperBound) / 2) else {
      return runs(over: span, isInside: isInside)
    }

    var start = span.lowerBound
    while !isInside(start) {
      start += 1
    }
    var end = span.upperBound
    while !isInside(end - 1) {
      end -= 1
    }
    return [start ..< end]
  }

  /// The runs of places within the span at which the test holds, each place checked.
  private static func runs(
    over span: Range<Int>,
    isInside: (Int) -> Bool,
  ) -> [Range<Int>] {
    var runs: [Range<Int>] = []
    var start: Int?
    for place in span {
      let isIn = isInside(place)
      if isIn, start == nil {
        start = place
      } else if !isIn, let first = start {
        runs.append(first ..< place)
        start = nil
      }
    }
    if let first = start {
      runs.append(first ..< span.upperBound)
    }

    return runs
  }
}
