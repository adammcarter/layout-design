import CoreGeometry

/// Every spot a rectangle is tried at beside its anchor: a grid of 4 from the anchor's near
/// corner less the rectangle and the farthest gap to its far corner and the farthest gap.
struct RoomGrid {
  let lefts: [Double]
  let tops: [Double]

  init(
    anchor: Rect,
    size: Size,
  ) {
    lefts = Array(
      stride(
        from: anchor.minX - size.width - RoomMetrics.farthest,
        through: anchor.maxX + RoomMetrics.farthest,
        by: RoomMetrics.step,
      ),
    )
    tops = Array(
      stride(
        from: anchor.minY - size.height - RoomMetrics.farthest,
        through: anchor.maxY + RoomMetrics.farthest,
        by: RoomMetrics.step,
      ),
    )
  }

  /// How many spots the grid beside the anchor has for a rectangle of the given size, worked
  /// out without building it; infinite when the numbers are too large to count.
  static func spotCount(
    anchor: Rect,
    size: Size,
  ) -> Double {
    let across = anchor.size.width + size.width + 2 * RoomMetrics.farthest
    let down = anchor.size.height + size.height + 2 * RoomMetrics.farthest
    let columns = max((across / RoomMetrics.step).rounded(.down) + 1, 0)
    let rows = max((down / RoomMetrics.step).rounded(.down) + 1, 0)
    return columns * rows
  }

  /// A cell's place in the fixed order, row by row, after today's spot.
  func rank(
    column: Int,
    row: Int,
  ) -> Int {
    1 + row * lefts.count + column
  }

  /// Every row, nearest the height given first.
  func rowsOutward(from height: Double) -> [Int] {
    var above = (tops.lastIndex { $0 <= height } ?? -1)
    var below = above + 1
    var rows: [Int] = []
    while above >= 0 || below < tops.count {
      let isAboveNearer = below >= tops.count
        || above >= 0 && height - tops[above] <= tops[below] - height
      if isAboveNearer {
        rows.append(above)
        above -= 1
      } else {
        rows.append(below)
        below += 1
      }
    }
    return rows
  }
}
