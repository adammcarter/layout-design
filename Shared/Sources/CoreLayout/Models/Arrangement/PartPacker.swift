import CoreGeometry

/// Packs parts that no link joins: boxes in no group into rows, towards a shape wider than
/// tall; the boxes of a group into lines across the flow, no line longer than a set breadth.
enum PartPacker {
  /// Where each part's corner goes, given each part's size. The parts keep their order,
  /// left to right and then row under row, and the rows end where that brings the whole
  /// nearest to the shape parts are packed towards.
  static func origins(of sizes: [Size]) -> [Point] {
    var best: [Point] = []
    var nearest = Double.infinity
    var limit = -ArrangementMetrics.partGap

    for size in sizes {
      limit += size.width + ArrangementMetrics.partGap
      let packed = rows(of: sizes, nowhereWiderThan: limit)
      let distance = distance(fromPackedShape: packed.bounds)
      if best.isEmpty || distance < nearest {
        best = packed.origins
        nearest = distance
      }
    }

    return best
  }

  /// Where each part's corner goes inside a group, given each part's size. The parts keep
  /// their order across the flow, each line as long as it can be without passing
  /// `ArrangementMetrics.groupLineBreadth`, and line after line along the flow.
  static func lines(
    of sizes: [Size],
    flow: ArrangementFlow,
  ) -> [Point] {
    let limit = ArrangementMetrics.groupLineBreadth
    guard flow == .right else {
      return rows(of: sizes, nowhereWiderThan: limit).origins
    }

    return rows(of: sizes.map(exchanging), nowhereWiderThan: limit).origins.map { corner in
      Point(x: corner.y, y: corner.x)
    }
  }

  /// The parts in rows, each row as long as the limit lets it be, with what they take up.
  private static func rows(
    of sizes: [Size],
    nowhereWiderThan limit: Double,
  ) -> (origins: [Point], bounds: Size) {
    var origins: [Point] = []
    var corner = Point.zero
    var rowHeight = 0.0
    var width = 0.0

    for size in sizes {
      if corner.x > 0, corner.x + size.width > limit + 0.5 {
        corner = Point(x: 0, y: corner.y + rowHeight + ArrangementMetrics.partGap)
        rowHeight = 0
      }

      origins.append(corner)
      width = max(width, corner.x + size.width)
      rowHeight = max(rowHeight, size.height)
      corner.x += size.width + ArrangementMetrics.partGap
    }

    return (origins: origins, bounds: Size(width: width, height: corner.y + rowHeight))
  }

  /// A size with its width and height exchanged.
  private static func exchanging(_ size: Size) -> Size {
    Size(width: size.height, height: size.width)
  }

  /// How many times too wide or too tall the bounds are for the packed shape; one is exact.
  private static func distance(fromPackedShape bounds: Size) -> Double {
    guard bounds.width > 0, bounds.height > 0 else {
      return .infinity
    }

    let ratio = bounds.width / bounds.height / ArrangementMetrics.packedShape
    return max(ratio, 1 / ratio)
  }
}
