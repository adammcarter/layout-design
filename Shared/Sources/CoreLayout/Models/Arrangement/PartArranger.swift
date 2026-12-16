import CoreGeometry

/// Arranges the boxes of one part in ranks along the flow.
struct PartArranger {
  /// The way the part's links run.
  let flow: ArrangementFlow

  private let isDown: Bool
  private let wrapReach: Double

  /// A rank of many boxes that reaches further across the flow than the wrap reach wraps
  /// onto several lines.
  init(
    flow: ArrangementFlow,
    wrapReach: Double,
  ) {
    self.flow = flow
    isDown = flow == .down
    self.wrapReach = wrapReach
  }

  /// Each box's frame, the part starting at the origin. A box's line is how far across the
  /// flow from its middle it is lined up with what it is linked to.
  func frames(
    of part: ArrangementPart,
    sizes: [Size],
    lines: [Double],
  ) -> [Rect] {
    let order = FlowOrder(boxCount: sizes.count, links: part.links)
    let steps = part.links.map { link in
      order.step(along: link)
    }
    let stepShifts = zip(part.links, part.shifts).map { link, shift in
      order.step(along: link).from == link.from
        ? (from: shift.from, to: shift.to)
        : (from: shift.to, to: shift.from)
    }
    let rankOfBox = order.ranks(along: steps)

    var layers = RankLayers(rankOfBox: rankOfBox, steps: steps, shifts: stepShifts)
    layers.untangle()
    let wrap = RankWrap(
      ranks: layers.ranks,
      stretches: layers.stretches,
      boxCount: layers.boxCount,
      breadths: sizes.map { isDown ? $0.width : $0.height },
      reach: wrapReach,
    )
    var wrapped = layers
    wrapped.ranks = wrap.lines
    var spreader = RankSpreader(
      layers: wrapped,
      widths: sizes.map { isDown ? $0.width : $0.height },
      lines: lines,
    )
    spreader.spread()

    let labels = part.links.indices.filter { part.links[$0].label != .zero }.map { place in
      let label = part.links[place].label
      let step = steps[place]

      return RankLabel(
        rank: rankOfBox[step.from],
        middle: (spreader.middles[step.from] + spreader.middles[layers.firstStops[place]]) / 2,
        breadth: isDown ? label.width : label.height,
        depth: isDown ? label.height : label.width,
      )
    }
    let bands = bands(wrap: wrap, rankCount: layers.ranks.count, sizes: sizes, labels: labels)
    let frames = sizes.indices.map { box in
      let across = isDown ? sizes[box].width : sizes[box].height
      let along = isDown ? sizes[box].height : sizes[box].width
      let band = bands[wrap.lineOfBox[box]]

      return frame(
        across: spreader.middles[box] - lines[box] - across / 2,
        along: band.start + (band.depth - along) / 2,
        size: sizes[box],
      )
    }

    return Self.fromOrigin(frames)
  }

  /// Where each line starts along the flow and how deep it is: as deep as its deepest box.
  /// The lines of one rank are the rank gap apart; ranks are a gap apart, wider where the
  /// labels of the links that start in a rank need it.
  private func bands(
    wrap: RankWrap,
    rankCount: Int,
    sizes: [Size],
    labels: [RankLabel],
  ) -> [(start: Double, depth: Double)] {
    let depths = wrap.lines.map { line in
      line.filter { $0 < sizes.count }.map { isDown ? sizes[$0].height : sizes[$0].width }
        .max() ?? 0
    }
    let gaps = RankLabel.gaps(for: labels, rankCount: rankCount)

    var start = 0.0
    return wrap.lines.indices.map { line in
      defer {
        let rank = wrap.rankOfLine[line]
        let isLast = line + 1 == wrap.lines.count || wrap.rankOfLine[line + 1] != rank
        start += depths[line] + (isLast ? gaps[rank] : ArrangementMetrics.rankGap)
      }
      return (start: start, depth: depths[line])
    }
  }

  private func frame(
    across: Double,
    along: Double,
    size: Size,
  ) -> Rect {
    Rect(
      origin: isDown ? Point(x: across, y: along) : Point(x: along, y: across),
      size: size,
    )
  }

  /// The frames moved together so that the leftmost starts at zero across and the topmost
  /// at zero down.
  private static func fromOrigin(_ frames: [Rect]) -> [Rect] {
    let left = frames.map(\.minX).min() ?? 0
    let top = frames.map(\.minY).min() ?? 0

    return frames.map { frame in
      Rect(
        origin: Point(x: frame.minX - left, y: frame.minY - top),
        size: frame.size,
      )
    }
  }
}
