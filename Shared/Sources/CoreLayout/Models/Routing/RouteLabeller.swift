import CoreGeometry

/// Finds each label a place on its own route where it lies over as little as it can.
///
/// A label stays where the rule for one route puts it when it lies over no other label, no
/// rectangle and no other route's line there. Else it is tried at spots along its route,
/// and takes the one that costs least: lying over another label costs most, then over a
/// rectangle, then over another route's line, then over an end or a corner of its own
/// route. Of two spots as clear, the nearer to where it started wins.
///
/// Labels are placed in the order of their links. One that still lies over a label or a
/// rectangle is then placed again together with each label near its route, the two taking
/// the pair of spots that costs least, so an earlier label makes room where it can.
///
/// Last, a label that lies across the edge of a group, or over the strip its title sits in,
/// slides along its route to the cheapest spot where, with the room it keeps round it, it lies
/// over no group's edge, no other label, no rectangle, no other route's line and not in the
/// room above a group where a note on it sits. With no such spot on its route it stays.
struct RouteLabeller {
  /// The rectangles a label should not lie over.
  private let solids: [Rect]

  /// The frames of the groups whose edges a label should not lie across.
  private let borders: [Rect]

  /// The corners of every route.
  private let paths: [[Point]]

  /// Every stretch of every route, as the rectangle with no width that it covers.
  private let lines: [[Rect]]

  /// The room each route's label takes; zero for a route with no label.
  private let sizes: [Size]

  /// Where the rule for one route puts each label.
  private let starts: [Point]

  /// Where each label is centred.
  private var spots: [Point]

  /// The frame of each label placed so far.
  private var frames: [Rect?]

  init(
    solids: [Rect],
    borders: [Rect] = [],
    paths: [[Point]],
    sizes: [Size],
    starts: [Point],
  ) {
    self.solids = solids
    self.borders = borders
    self.paths = paths
    self.sizes = sizes
    self.starts = starts
    lines = paths.map { path in
      zip(path, path.dropFirst()).map { from, to in
        Rect(origin: from, size: .zero).union(Rect(origin: to, size: .zero))
      }
    }
    spots = starts
    frames = Array(repeating: nil, count: paths.count)
  }

  /// Whether a label of a size has a spot on a route, where the rule for one route puts it
  /// or along it, at which it lies over no rectangle.
  static func hasRoom(
    for size: Size,
    on route: Route,
    clearOf solids: [Rect],
  ) -> Bool {
    let labeller = RouteLabeller(
      solids: solids,
      paths: [route.points],
      sizes: [size],
      starts: [route.labelPoint],
    )

    return ([route.labelPoint] + labeller.candidates(for: 0)).contains { spot in
      let frame = labeller.frame(of: 0, at: spot)
      return !solids.contains { solid in
        solid.intersects(frame)
      }
    }
  }

  /// The spot each route's label is centred on; where it started, for a route with none.
  mutating func labelPoints() -> [Point] {
    for route in paths.indices where sizes[route] != .zero {
      let found = best(for: route)
      put(route, at: found.spot)
      guard found.cost >= RouteMetrics.labelOverBoxCost else {
        continue
      }

      for other in labels(near: route) {
        placeTogether(route, other)
      }
    }

    for route in paths.indices where sizes[route] != .zero && crossesBorder(frames[route]) {
      if let spot = spotOffBorders(for: route) {
        put(route, at: spot)
      }
    }

    return spots
  }

  /// The cheapest spot on a route where its label lies across no group's edge and, with the
  /// room it keeps round it, over no other label, no rectangle and no other route's line;
  /// none when there is no such spot.
  private func spotOffBorders(for route: Int) -> Point? {
    var best: (spot: Point, cost: Double)?
    for spot in candidates(for: route) where isClear(frame(of: route, at: spot), route: route) {
      let cost = cost(of: spot, route: route, isStart: false)
      if cost < best?.cost ?? .infinity {
        best = (spot: spot, cost: cost)
      }
    }

    return best?.spot
  }

  /// Whether a label's frame, with the room it keeps round it, lies over nothing: no group's
  /// edge, no other label, no rectangle, no other route's line and not the room above a group.
  private func isClear(
    _ frame: Rect,
    route: Int,
  ) -> Bool {
    let apart = apart(frame)
    let isOverLabel = frames.indices.contains { other in
      other != route && frames[other]?.intersects(apart) == true
    }
    let isOverBox = solids.contains { solid in
      solid.intersects(apart)
    }
    let isOverNoteRoom = borders.contains { border in
      frame.intersects(
        Rect(
          x: border.minX,
          y: border.minY - RouteMetrics.groupNoteRoom,
          width: border.size.width,
          height: RouteMetrics.groupNoteRoom,
        ),
      )
    }
    let isOverLine = lines.indices.contains { other in
      other != route && lines[other].contains { line in
        apart.intersects(line)
      }
    }

    return !crossesBorder(frame) && !isOverLabel && !isOverBox && !isOverLine && !isOverNoteRoom
  }

  /// Whether a label's frame lies across the edge of a group, or over the strip along its
  /// top edge that its title sits in: neither clear outside the group nor clear inside it.
  private func crossesBorder(_ label: Rect?) -> Bool {
    guard let label else {
      return false
    }

    let gap = RouteMetrics.labelBorderGap
    let strip = RouteMetrics.labelTitleStrip
    return borders.contains { border in
      let outside = Rect(
        x: border.minX - gap,
        y: border.minY - strip.above,
        width: border.size.width + 2 * gap,
        height: border.size.height + strip.above + gap,
      )
      let inside = Rect(
        x: border.minX + gap,
        y: border.minY + strip.below,
        width: border.size.width - 2 * gap,
        height: border.size.height - strip.below - gap,
      )
      let isInside = inside.contains(label.origin)
        && inside.contains(Point(x: label.maxX, y: label.maxY))

      return label.intersects(outside) && !isInside
    }
  }

  private mutating func put(
    _ route: Int,
    at spot: Point,
  ) {
    spots[route] = spot
    frames[route] = frame(of: route, at: spot)
  }

  /// Places two labels again, at the pair of spots that costs least between them.
  private mutating func placeTogether(
    _ route: Int,
    _ other: Int,
  ) {
    var pair = (route: spots[route], other: spots[other])
    frames[route] = nil
    var least = cost(of: spots[other], route: other, isStart: false)
    frames[route] = frame(of: route, at: spots[route])
    least += cost(of: spots[route], route: route, isStart: false)

    for spot in candidates(for: other) {
      frames[route] = nil
      frames[other] = frame(of: other, at: spot)
      let cost = cost(of: spot, route: other, isStart: false)
      guard cost < least else {
        continue
      }

      let found = best(for: route)
      if cost + found.cost < least {
        least = cost + found.cost
        pair = (route: found.spot, other: spot)
      }
    }

    put(other, at: pair.other)
    put(route, at: pair.route)
  }

  /// The labels already placed that lie over a spot the route's label could take.
  private func labels(near route: Int) -> [Int] {
    let tried = candidates(for: route).map { spot in
      apart(frame(of: route, at: spot))
    }

    return frames.indices.filter { other in
      guard other != route, let frame = frames[other] else {
        return false
      }

      return tried.contains { spot in
        spot.intersects(frame)
      }
    }
  }

  /// The spot that costs a route's label least, with the other labels where they are. Its
  /// start costs nothing where the label lies over nothing there.
  private func best(for route: Int) -> (spot: Point, cost: Double) {
    var best = (spot: starts[route], cost: cost(of: starts[route], route: route, isStart: true))
    for spot in candidates(for: route) where best.cost > 0 {
      let cost = cost(of: spot, route: route, isStart: false)
      if cost < best.cost {
        best = (spot: spot, cost: cost)
      }
    }

    return best
  }

  /// The spots a label is tried at: along every stretch a step apart, kept in from the
  /// stretch's ends by half the label's length; the middle of a stretch too short for that.
  private func candidates(for route: Int) -> [Point] {
    let path = paths[route]
    let size = sizes[route]

    return zip(path, path.dropFirst()).flatMap { from, to -> [Point] in
      let length = abs(to.x - from.x) + abs(to.y - from.y)
      let inset = (from.y == to.y ? size.width : size.height) / 2 + RouteMetrics.labelInset
      guard length > 0 else {
        return []
      }
      guard length > 2 * inset else {
        return [Point(x: (from.x + to.x) / 2, y: (from.y + to.y) / 2)]
      }

      return stride(from: inset, through: length - inset, by: RouteMetrics.labelStep).map { far in
        Point(
          x: from.x + (to.x - from.x) * far / length,
          y: from.y + (to.y - from.y) * far / length,
        )
      }
    }
  }

  /// What a route's label costs centred on a spot: what it lies over there, and how far it
  /// is from where it started. A label at its start that lies over no other label, no
  /// rectangle and no other route's line costs nothing.
  private func cost(
    of spot: Point,
    route: Int,
    isStart: Bool,
  ) -> Double {
    let frame = frame(of: route, at: spot)
    let apart = apart(frame)
    let labels = frames.indices.count { other in
      guard other != route, let label = frames[other] else {
        return false
      }

      return label.intersects(apart)
    }
    let boxes = solids.count { solid in
      solid.intersects(frame)
    }
    let others = lines.indices.count { other in
      other != route && lines[other].contains { line in
        frame.intersects(line)
      }
    }
    guard !isStart || labels + boxes + others > 0 else {
      return 0
    }

    return Double(labels) * RouteMetrics.labelOverLabelCost
      + Double(boxes) * RouteMetrics.labelOverBoxCost
      + Double(others) * RouteMetrics.labelOverLineCost
      + ownCost(of: frame, route: route)
      + (abs(spot.x - starts[route].x) + abs(spot.y - starts[route].y))
      * RouteMetrics.labelDistanceCost
  }

  /// What a label costs for lying over the ends of its own route, and over any stretch of
  /// it but the one it sits on.
  private func ownCost(
    of frame: Rect,
    route: Int,
  ) -> Double {
    let clear = frame.insetBy(
      horizontal: -RouteMetrics.labelEndClearance,
      vertical: -RouteMetrics.labelEndClearance,
    )
    let ends = [paths[route].first, paths[route].last].compactMap(\.self).count { end in
      clear.contains(end)
    }
    let stretches = lines[route].count { line in
      frame.intersects(line)
    }

    return Double(ends) * RouteMetrics.labelOverEndCost
      + Double(max(stretches - 1, 0)) * RouteMetrics.labelOverCornerCost
  }

  /// A label's frame with the room it keeps from other labels round it.
  private func apart(_ frame: Rect) -> Rect {
    frame.insetBy(horizontal: -RouteMetrics.labelGap, vertical: -RouteMetrics.labelGap)
  }

  private func frame(
    of route: Int,
    at spot: Point,
  ) -> Rect {
    Rect(
      x: spot.x - sizes[route].width / 2,
      y: spot.y - sizes[route].height / 2,
      width: sizes[route].width,
      height: sizes[route].height,
    )
  }
}
