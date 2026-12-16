extension RoomRows {
  static func isSlanted(_ stretch: RoomStretch) -> Bool {
    stretch.from.x != stretch.to.x && stretch.from.y != stretch.to.y
  }

  /// The stretches of each owner, in the owners' order.
  static func owners(of stretches: [RoomStretch]) -> [[RoomStretch]] {
    var owners: [[RoomStretch]] = []
    var current: [RoomStretch] = []
    for stretch in stretches {
      if let last = current.last, last.owner != stretch.owner {
        owners.append(current)
        current = []
      }
      current.append(stretch)
    }
    if !current.isEmpty {
      owners.append(current)
    }
    return owners
  }

  /// The cells at which one owner's stretches pass through the rectangle's reach, as blocks
  /// that do not overlap.
  static func blocks(
    of owner: [RoomStretch],
    axes: RoomAxes,
  ) -> [RoomPiece] {
    let pieces = owner.flatMap { stretch in
      pieces(of: stretch, rows: axes.rows, columns: axes.columns)
    }
    return owner.count > 1 ? union(of: pieces) : pieces
  }

  /// The same cells as the pieces, as blocks that do not overlap.
  private static func union(of pieces: [RoomPiece]) -> [RoomPiece] {
    let edges = Set(pieces.flatMap { piece in
      [piece.firstRow, piece.endRow]
    }).sorted()

    var union: [RoomPiece] = []
    for (top, bottom) in zip(edges, edges.dropFirst()) {
      let spans = pieces.filter { piece in
        piece.firstRow <= top && bottom <= piece.endRow
      }.map(\.columns).sorted { first, second in
        first.lowerBound < second.lowerBound
      }

      var reach = Int.min
      for span in spans where span.upperBound > max(span.lowerBound, reach) {
        union.append(
          RoomPiece(rows: top ..< bottom, columns: max(span.lowerBound, reach) ..< span.upperBound),
        )
        reach = span.upperBound
      }
    }
    return union
  }
}
