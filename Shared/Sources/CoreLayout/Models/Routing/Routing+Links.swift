import CoreGeometry

public extension Routing {
  /// Routes every link of a set of rectangles.
  ///
  /// A link is routed by the rule for two rectangles (`Route(from:to:lane:)`) where that
  /// route runs through no other rectangle; else by the best way round the rectangles in its
  /// way: the shortest along lines beside them, with a bend counted as extra length. A link
  /// with no way round keeps the rule's route. A rectangle that is open is gone round only
  /// by the links that neither end on it nor on a rectangle it holds.
  ///
  /// Routes that would lie on one line are then moved apart: side by side, in the order
  /// that crosses least, closer together where a side or a gap is short of room. A route
  /// that shares no line with another stays where the steps above put it.
  ///
  /// A labelled link whose label would lie over a rectangle wherever it sat on that route
  /// takes a route with one corner instead, where one has room for the label and runs
  /// through no rectangle: the one with the longer stretch.
  ///
  /// A label stays on the longest stretch of its route where nothing is under it there;
  /// else it moves along its route to the spot where it lies over least: off other labels
  /// first, then off rectangles, then off other routes' lines. A label that would lie across
  /// an open rectangle's edge, or over the strip along its top edge, slides along its route to
  /// the cheapest spot clear of every such edge, of every label, rectangle and other route's
  /// line, and of the room above each open rectangle, where it has one.
  ///
  /// Links between the same two rectangles, whichever way they point, get a lane each so they
  /// run side by side; a link from a rectangle to itself loops round its corner, each further
  /// loop outside the one before. A link that names a rectangle outside the list gets a
  /// route with no length at the origin.
  init(
    of boxes: [RoutingBox],
    joinedBy links: [RoutingLink],
  ) {
    let walls = RouteWalls(boxes: boxes)
    let solids = walls.solids
    let lanes = Self.lanes(of: links)
    let shared = RouteGrid(solids: solids)
    var grids: [[Int]: RouteGrid] = [:]
    var alone: [Route] = []
    for (link, lane) in zip(links, lanes) {
      let closed = walls.closed(to: link)
      let grid = grids[closed] ?? shared.adding(walls.frames(of: closed))
      grids[closed] = grid
      alone.append(Self.route(of: link, lane: lane, between: boxes, past: walls, round: grid))
    }

    var spreader = RouteSpreader(
      paths: alone.map(\.points),
      ends: links.map { link in
        Self.isRouted(link, between: boxes)
          ? (from: boxes[link.from].frame, to: boxes[link.to].frame)
          : nil
      },
      solids: solids,
    )
    spreader.spread()

    let starts = links.indices.map { place in
      let path = spreader.paths[place]
      guard path != alone[place].points else {
        return alone[place].labelPoint
      }

      let isForward = links[place].from <= links[place].to
      return RoutePlanner(lane: lanes[place])
        .route(along: isForward ? path : path.reversed())
        .labelPoint
    }
    var labeller = RouteLabeller(
      solids: solids,
      borders: boxes.filter(\.isOpen).map(\.frame),
      paths: spreader.paths,
      sizes: links.map(\.label),
      starts: starts,
    )
    let routes = zip(spreader.paths, labeller.labelPoints()).map { path, labelPoint in
      Route(points: path, labelPoint: labelPoint)
    }

    self.init(routes: routes)
  }

  /// Whether a link joins two different rectangles of the list.
  private static func isRouted(
    _ link: RoutingLink,
    between boxes: [RoutingBox],
  ) -> Bool {
    boxes.indices.contains(link.from) && boxes.indices.contains(link.to) && link.from != link.to
  }

  /// A link's route with no other link in mind.
  private static func route(
    of link: RoutingLink,
    lane: RouteLane,
    between boxes: [RoutingBox],
    past walls: RouteWalls,
    round grid: RouteGrid,
  ) -> Route {
    guard boxes.indices.contains(link.from), boxes.indices.contains(link.to) else {
      return Route(points: [.zero, .zero], labelPoint: .zero)
    }
    guard link.from != link.to else {
      return Route(loopingOn: boxes[link.from].frame, lane: lane)
    }

    let direct = Route(from: boxes[link.from].frame, to: boxes[link.to].frame, lane: lane)
    let others = walls.others(for: link)
    let isBlocked = others.contains { other in
      direct.runs(through: other)
    }
    guard !isBlocked else {
      return route(round: grid, of: link, between: boxes) ?? direct
    }

    return route(withRoomFor: link, between: boxes, past: walls, insteadOf: direct) ?? direct
  }

  /// A route with one corner that has room for a link's label, when the rule's route has
  /// none: the one with the longest stretch, of those that run through no rectangle. It is
  /// looked for from the rectangle given first, so a link and its reverse get the same one.
  private static func route(
    withRoomFor link: RoutingLink,
    between boxes: [RoutingBox],
    past walls: RouteWalls,
    insteadOf direct: Route,
  ) -> Route? {
    let solids = walls.solids
    guard
      link.label != .zero,
      !RouteLabeller.hasRoom(for: link.label, on: direct, clearOf: solids)
    else {
      return nil
    }

    let ends = ends(of: link)
    let others = walls.others(for: link)
    var best: Route?
    for route in RoutePlanner(lane: .only)
      .cornered(from: boxes[ends[0]].frame, to: boxes[ends[1]].frame)
    {
      let isBlocked = others.contains { other in
        route.runs(through: other)
      }
      guard
        !isBlocked,
        RouteLabeller.hasRoom(for: link.label, on: route, clearOf: solids),
        route.longestStretch > best?.longestStretch ?? 0
      else {
        continue
      }

      best = route
    }

    return best.map { route in
      link.from == ends[0]
        ? route
        : Route(points: route.points.reversed(), labelPoint: route.labelPoint)
    }
  }

  /// The lane of each link among the links that join the same two rectangles.
  private static func lanes(of links: [RoutingLink]) -> [RouteLane] {
    var laneCounts: [[Int]: Int] = [:]
    for link in links {
      laneCounts[ends(of: link), default: 0] += 1
    }

    var lanesUsed: [[Int]: Int] = [:]
    return links.map { link in
      let ends = ends(of: link)
      defer {
        lanesUsed[ends, default: 0] += 1
      }

      return RouteLane(index: lanesUsed[ends, default: 0], count: laneCounts[ends, default: 1])
    }
  }

  /// The two rectangles a link joins, the same whichever way it points.
  private static func ends(of link: RoutingLink) -> [Int] {
    [min(link.from, link.to), max(link.from, link.to)]
  }

  /// The best way round for a link, looked for from the rectangle given first so that a link
  /// and its reverse get the same way; none when there is no way.
  private static func route(
    round grid: RouteGrid,
    of link: RoutingLink,
    between boxes: [RoutingBox],
  ) -> Route? {
    let ends = ends(of: link)
    var search = RouteSearch(grid: grid, from: boxes[ends[0]].frame, to: boxes[ends[1]].frame)
    guard let corners = search.corners() else {
      return nil
    }

    let route = RoutePlanner(lane: .only).route(along: corners)
    return link.from == ends[0]
      ? route
      : Route(points: route.points.reversed(), labelPoint: route.labelPoint)
  }
}

extension Route {
  /// The length of the route's longest stretch.
  var longestStretch: Double {
    zip(points, points.dropFirst())
      .map { start, end in
        abs(end.x - start.x) + abs(end.y - start.y)
      }
      .max() ?? 0
  }

  /// Whether any stretch of the route, across or down, passes through the inside of the
  /// rectangle.
  func runs(through rect: Rect) -> Bool {
    zip(points, points.dropFirst()).contains { start, end in
      rect.intersects(Rect(origin: start, size: .zero).union(Rect(origin: end, size: .zero)))
    }
  }
}
