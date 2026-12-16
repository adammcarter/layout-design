import CoreGeometry

/// Looks for the best way from one rectangle to another along a grid's lines: the shortest,
/// with every bend counted as extra length. The same two rectangles always get the same way.
struct RouteSearch {
  /// Where a route leaves or reaches a rectangle: the middle of a side, and the spot
  /// straight out from it where the route joins the lines.
  private struct Exit {
    let heading: RouteHeading
    let port: Point
    let reach: Double
    let node: Int
  }

  /// What is known of a stretch between two neighbouring places.
  private enum Stretch: UInt8 {
    case unknown
    case clear
    case blocked
  }

  private let grid: RouteGrid
  private let columns: [Double]
  private let rows: [Double]
  private let starts: [Exit]
  private let goals: [Exit]

  /// Where each goal joins the lines.
  private let goalSpots: [Point]

  /// What is known of each stretch from a place to the next one across, then to the next one
  /// down: two to a place.
  private var stretches: [Stretch]

  /// For each line across, then each line down, the grown rectangles it passes through, once
  /// looked for.
  private var acrossWalls: [[Rect]?]
  private var downWalls: [[Rect]?]

  /// The cheapest cost found so far of each state: a place where two lines meet and the
  /// heading it was reached on, then one state for each way of arriving.
  private var costs: [Double]

  /// The state each state was reached from; below zero where a route starts.
  private var previous: [Int]

  private var heap = RouteHeap()

  /// The first of the states that stand for having arrived.
  private var firstArrival: Int {
    columns.count * rows.count * 4
  }

  init(
    grid: RouteGrid,
    from start: Rect,
    to end: Rect,
  ) {
    let lines = grid.lines(reaching: [start, end])
    let goals = Self.exits(of: end, grid: grid, lines: lines)

    self.grid = grid
    columns = lines.columns
    rows = lines.rows
    starts = Self.exits(of: start, grid: grid, lines: lines)
    self.goals = goals
    goalSpots = goals.map { goal in
      Point(
        x: lines.columns[goal.node % lines.columns.count],
        y: lines.rows[goal.node / lines.columns.count],
      )
    }
    let stateCount = lines.columns.count * lines.rows.count * 4 + goals.count
    costs = Array(repeating: .infinity, count: stateCount)
    previous = Array(repeating: -1, count: stateCount)
    stretches = Array(repeating: .unknown, count: lines.columns.count * lines.rows.count * 2)
    acrossWalls = Array(repeating: nil, count: lines.rows.count)
    downWalls = Array(repeating: nil, count: lines.columns.count)
  }

  /// The corners of the best way, from the middle of a side of the first rectangle to the
  /// middle of a side of the second; none when there is no way, or none was found in time.
  mutating func corners() -> [Point]? {
    for exit in starts {
      reach(exit.node * 4 + exit.heading.rawValue, cost: exit.reach, from: -1)
    }

    var steps = 0
    while steps < RouteMetrics.searchLimit, let entry = heap.takeFirst() {
      guard entry.cost <= costs[entry.state] else {
        continue
      }
      guard entry.state < firstArrival else {
        return corners(arrivingAt: entry.state)
      }

      steps += 1
      lookOn(from: entry.state, cost: entry.cost)
    }

    return nil
  }

  /// Reaches every state one step on from a state.
  private mutating func lookOn(
    from state: Int,
    cost: Double,
  ) {
    let node = state / 4
    let heading = RouteHeading.allCases[state % 4]
    for (place, goal) in goals.enumerated() where goal.node == node && goal.heading != heading {
      let turn = heading == goal.heading.opposite ? 0 : RouteMetrics.bendCost
      reach(firstArrival + place, cost: cost + goal.reach + turn, from: state)
    }

    let spot = point(at: node)
    for next in RouteHeading.allCases where next != heading.opposite {
      guard let neighbour = self.node(after: node, heading: next) else {
        continue
      }

      guard isClear(from: node, to: neighbour, heading: next) else {
        continue
      }

      let nextSpot = point(at: neighbour)
      let length = abs(nextSpot.x - spot.x) + abs(nextSpot.y - spot.y)
      let turn = next == heading ? 0 : RouteMetrics.bendCost
      reach(neighbour * 4 + next.rawValue, cost: cost + length + turn, from: state)
    }
  }

  /// Notes a way to a state, if it is cheaper than any way there so far.
  private mutating func reach(
    _ state: Int,
    cost: Double,
    from origin: Int,
  ) {
    guard cost < costs[state] else {
      return
    }

    costs[state] = cost
    previous[state] = origin
    heap.add(state: state, cost: cost, promise: cost + leastLeft(from: state))
  }

  /// The least any way on from a state can cost: the distance to the nearest spot a route
  /// arrives at, and on to the rectangle.
  private func leastLeft(from state: Int) -> Double {
    guard state < firstArrival else {
      return 0
    }

    guard !goals.isEmpty else {
      return 0
    }

    let spot = point(at: state / 4)
    var least = Double.infinity
    for (goal, arrival) in zip(goals, goalSpots) {
      least = min(least, abs(arrival.x - spot.x) + abs(arrival.y - spot.y) + goal.reach)
    }

    return least
  }

  /// Whether the stretch from a place to its neighbour that way keeps clear of every
  /// rectangle, as the grid says of the stretch between their two spots; each stretch is
  /// looked at once, against only the rectangles its line passes through.
  private mutating func isClear(
    from node: Int,
    to neighbour: Int,
    heading: RouteHeading,
  ) -> Bool {
    let first = min(node, neighbour)
    let stretch = first * 2 + (heading.isAcross ? 0 : 1)
    switch stretches[stretch] {
    case .clear:
      return true
    case .blocked:
      return false
    case .unknown:
      let isClear = heading.isAcross ? isClearAcross(from: first) : isClearDown(from: first)
      stretches[stretch] = isClear ? .clear : .blocked
      return isClear
    }
  }

  /// Whether the stretch from a place to the next one across keeps clear of every grown
  /// rectangle: the same test as `Rect.intersects` with the stretch as a rectangle of no
  /// height.
  private mutating func isClearAcross(from node: Int) -> Bool {
    let row = node / columns.count
    let column = node % columns.count
    let walls = acrossWalls[row] ?? grid.walls(acrossAt: rows[row])
    acrossWalls[row] = walls
    let start = columns[column]
    let end = start + (columns[column + 1] - start)

    return !walls.contains { wall in
      wall.minX < end && start < wall.maxX
    }
  }

  /// Whether the stretch from a place to the next one down keeps clear of every grown
  /// rectangle: the same test as `Rect.intersects` with the stretch as a rectangle of no
  /// width.
  private mutating func isClearDown(from node: Int) -> Bool {
    let row = node / columns.count
    let column = node % columns.count
    let walls = downWalls[column] ?? grid.walls(downAt: columns[column])
    downWalls[column] = walls
    let start = rows[row]
    let end = start + (rows[row + 1] - start)

    return !walls.contains { wall in
      wall.minY < end && start < wall.maxY
    }
  }

  private func corners(arrivingAt arrival: Int) -> [Point]? {
    var points = [goals[arrival - firstArrival].port]
    var first = previous[arrival]
    var state = first
    while state >= 0 {
      points.append(point(at: state / 4))
      first = state
      state = previous[state]
    }

    let start = starts.first { exit in
      exit.node == first / 4 && exit.heading.rawValue == first % 4
    }
    guard let start else {
      return nil
    }

    let corners = Self.straightened(points.reversed(), from: start.port)
    return corners.count > 1 ? corners : nil
  }

  private func point(at node: Int) -> Point {
    Point(x: columns[node % columns.count], y: rows[node / columns.count])
  }

  /// The place one line on from a place; none at the edge of the lines.
  private func node(
    after node: Int,
    heading: RouteHeading,
  ) -> Int? {
    let column = node % columns.count
    let row = node / columns.count

    switch heading {
    case .right: return column + 1 < columns.count ? node + 1 : nil
    case .left: return column > 0 ? node - 1 : nil
    case .bottom: return row + 1 < rows.count ? node + columns.count : nil
    case .top: return row > 0 ? node - columns.count : nil
    }
  }

  private static func exits(
    of rect: Rect,
    grid: RouteGrid,
    lines: (columns: [Double], rows: [Double]),
  ) -> [Exit] {
    RouteHeading.allCases.compactMap { heading in
      guard let reach = grid.reach(from: rect, heading: heading) else {
        return nil
      }

      let port = heading.port(of: rect)
      let spot = heading.point(port, movedBy: reach)
      guard
        let column = lines.columns.firstIndex(of: spot.x),
        let row = lines.rows.firstIndex(of: spot.y)
      else {
        return nil
      }

      return Exit(
        heading: heading,
        port: port,
        reach: reach,
        node: column + row * lines.columns.count,
      )
    }
  }

  /// The points from a start on, with any that repeat the one before or lie on a straight
  /// stretch between their neighbours left out.
  private static func straightened(
    _ points: [Point],
    from start: Point,
  ) -> [Point] {
    var corners = [start]
    for point in points where corners.last != point {
      let count = corners.count
      let isInLine = count > 1 && (
        (corners[count - 2].x == corners[count - 1].x && corners[count - 1].x == point.x)
          || (corners[count - 2].y == corners[count - 1].y && corners[count - 1].y == point.y)
      )
      if isInLine {
        corners[count - 1] = point
      } else {
        corners.append(point)
      }
    }

    return corners
  }
}
