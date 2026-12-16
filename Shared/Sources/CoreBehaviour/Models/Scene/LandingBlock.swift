import CoreGeometry
import CoreLayout

/// Shapes that land together with no connector to place them by, laid out as one block of rows:
/// as many columns as the square root of their number, rounded up, filled in their order left to
/// right, then down. Each column is as wide as its widest shape and each row as tall as its
/// tallest, the box gap between them, and each shape is centred in its cell.
struct LandingBlock {
  /// Each shape's frame in the block, its top left corner at the origin, in the shapes' order.
  let cells: [Rect]
  /// The room the whole block takes.
  let size: Size

  init(sizes: [Size]) {
    let gap = Arrangement.boxGap
    let columns = max(1, Int(Double(sizes.count).squareRoot().rounded(.up)))
    let rows = (sizes.count + columns - 1) / columns
    var widths = Array(repeating: 0.0, count: columns)
    var heights = Array(repeating: 0.0, count: max(1, rows))
    for (index, size) in sizes.enumerated() {
      widths[index % columns] = max(widths[index % columns], size.width)
      heights[index / columns] = max(heights[index / columns], size.height)
    }

    let lefts = Self.starts(of: widths, gap: gap)
    let tops = Self.starts(of: heights, gap: gap)
    cells = sizes.enumerated().map { index, size in
      let column = index % columns
      let row = index / columns
      return Rect(
        origin: Point(
          x: lefts[column] + (widths[column] - size.width) / 2,
          y: tops[row] + (heights[row] - size.height) / 2,
        ),
        size: size,
      )
    }
    size = Size(
      width: (lefts.last ?? 0) + (widths.last ?? 0),
      height: (tops.last ?? 0) + (heights.last ?? 0),
    )
  }

  /// The first shape's frame in the block, which lands where a lone shape would.
  var lead: Rect {
    cells.first ?? Rect(origin: .zero, size: size)
  }

  /// Where each of the lines starts, the gap between one and the next.
  private static func starts(
    of lengths: [Double],
    gap: Double,
  ) -> [Double] {
    var start = 0.0
    return lengths.map { length in
      defer {
        start += length + gap
      }
      return start
    }
  }
}
