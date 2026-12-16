import CoreBehaviour
import CoreGraphics

public extension ScenePainter {
  /// How wide a dot of the grid is, in points on screen, at any zoom.
  static let gridDotDiameter = 1.75

  /// This painter, painting the grid, if one is given, behind the scene wherever it paints the
  /// canvas colour: `paintCanvas` and `ScenePicture.image`. `paint` never paints it.
  func showingGrid(_ grid: CanvasGrid?) -> ScenePainter {
    var painter = self
    painter.grid = grid
    return painter
  }

  /// Paints the dots of the painter's grid that touch the rectangle, in the scene's own units,
  /// only those touching what is being drawn (`drawing(only:)`): each a round dot at a multiple
  /// of the spacing the zoom shows (`CanvasGrid.spacing(atZoom:)`), `gridDotDiameter` points
  /// across on screen, in the canvas's own dot colour, each once however many rectangles touch
  /// it. Nothing is painted with no grid. It answers how many dots it painted.
  @discardableResult
  func paintGrid(
    across rect: CGRect,
    in context: CGContext,
  ) -> Int {
    guard let grid, zoom.isFinite, zoom > 0, !rect.isNull, !rect.isInfinite else {
      return 0
    }

    let spacing = grid.spacing(atZoom: zoom)
    let radius = Self.gridDotDiameter / 2 / zoom
    let areas = (drawingAreas ?? [rect]).map { area in
      area.intersection(rect)
    }
    let rows = Self.runs(touching: areas, spacing: spacing, radius: radius)
    guard !rows.isEmpty else {
      return 0
    }

    // A row of dots drawn once at the pixels it covers on the device, in strips of 64, 16, 4 and
    // 1 dots, then stamped along each run: far cheaper than shaping every dot's curve again.
    let device = context.userSpaceToDeviceSpaceTransform
    let pixelsPerUnit = (device.a * device.a + device.b * device.b).squareRoot()
    guard pixelsPerUnit.isFinite, pixelsPerUnit > 0 else {
      return 0
    }

    let strips = DotStrips(
      diameter: radius * 2 * pixelsPerUnit,
      spacing: spacing * pixelsPerUnit,
      color: palette.gridDot,
    )
    let half = Double(strips.side) / 2 / pixelsPerUnit
    var count = 0
    for (row, runs) in rows {
      for run in runs {
        var column = run.lowerBound
        while column < run.upperBound {
          let length = DotStrips.lengths.first { length in
            length <= run.upperBound - column
          } ?? 1
          guard let strip = strips.image(of: length) else {
            return count
          }

          context.draw(strip, in: CGRect(
            x: Double(column) * spacing - half,
            y: Double(row) * spacing - half,
            width: Double(strip.width) / pixelsPerUnit,
            height: Double(strip.height) / pixelsPerUnit,
          ))
          column += length
        }
        count += run.count
      }
    }
    return count
  }

  /// The columns of each row the areas touch, as runs of columns, each row's runs joined where
  /// they overlap or meet, so every dot is in them once however many areas touch it.
  private static func runs(
    touching areas: [CGRect],
    spacing: Double,
    radius: Double,
  ) -> [Int: [Range<Int>]] {
    var rows: [Int: [Range<Int>]] = [:]
    for area in areas where !area.isNull && !area.isEmpty {
      let columns = multiples(of: spacing, from: area.minX - radius, to: area.maxX + radius)
      guard !columns.isEmpty else {
        continue
      }

      for row in multiples(of: spacing, from: area.minY - radius, to: area.maxY + radius) {
        rows[row, default: []].append(columns)
      }
    }
    return rows.mapValues(merged)
  }

  /// The runs joined where they overlap or meet, in order.
  private static func merged(_ runs: [Range<Int>]) -> [Range<Int>] {
    var joined: [Range<Int>] = []
    for run in runs.sorted(by: { one, other in one.lowerBound < other.lowerBound }) {
      if let last = joined.last, run.lowerBound <= last.upperBound {
        joined[joined.count - 1] = last.lowerBound ..< max(last.upperBound, run.upperBound)
      } else {
        joined.append(run)
      }
    }
    return joined
  }

  /// The whole numbers whose multiples of the spacing lie from the one end to the other; none
  /// when no multiple does.
  private static func multiples(
    of spacing: Double,
    from start: Double,
    to end: Double,
  ) -> Range<Int> {
    let first = Int((start / spacing).rounded(.up))
    let last = Int((end / spacing).rounded(.down))
    return first ..< max(first, last + 1)
  }
}
