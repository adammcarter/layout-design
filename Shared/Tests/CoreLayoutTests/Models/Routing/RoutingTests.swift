import CoreGeometry
import CoreLayout
import Testing

struct RoutingTests {
  private static let home = RouteSample.home
  private static let other = RouteSample.apart[1]
  private static let third = RouteSample.apart[5]

  private static func link(
    _ from: Int,
    _ to: Int,
  ) -> RoutingLink {
    RoutingLink(from: from, to: to)
  }

  private static func routing(
    _ frames: [Rect],
    _ links: [RoutingLink],
    open: Set<Int> = [],
  ) -> Routing {
    Routing(
      of: frames.enumerated().map { place, frame in
        RoutingBox(frame: frame, isOpen: open.contains(place))
      },
      joinedBy: links,
    )
  }

  @Test
  func `no links make no routes`() {
    #expect(Self.routing([Self.home, Self.other], []).routes.isEmpty)
  }

  @Test(arguments: RouteSample.apart)
  func `a lone link is routed by the rule for two rectangles`(other: Rect) {
    let routing = Self.routing([Self.home, other], [Self.link(0, 1)])

    #expect(routing.routes == [Route(from: Self.home, to: other)])
  }

  @Test
  func `every link gets a route, in the links' order`() {
    let boxes = [Self.home, Self.other, Self.third]

    let routing = Self.routing(boxes, [Self.link(2, 0), Self.link(0, 1)])

    #expect(
      routing.routes == [
        Route(from: Self.third, to: Self.home),
        Route(from: Self.home, to: Self.other),
      ],
    )
  }

  @Test
  func `links between the same two rectangles, whichever way they point, get a lane each`() {
    let links = [Self.link(0, 1), Self.link(1, 0), Self.link(0, 2), Self.link(0, 1)]

    let routing = Self.routing([Self.home, Self.other, Self.third], links)

    #expect(
      routing.routes == [
        Route(from: Self.home, to: Self.other, lane: RouteLane(index: 0, count: 3)),
        Route(from: Self.other, to: Self.home, lane: RouteLane(index: 1, count: 3)),
        Route(from: Self.home, to: Self.third),
        Route(from: Self.home, to: Self.other, lane: RouteLane(index: 2, count: 3)),
      ],
    )
  }

  @Test
  func `a link from a rectangle to itself loops round its corner, each loop outside the last`() {
    let links = [Self.link(1, 1), Self.link(0, 1), Self.link(1, 1)]

    let routing = Self.routing([Self.home, Self.other], links)

    #expect(
      routing.routes == [
        Route(loopingOn: Self.other, lane: RouteLane(index: 0, count: 2)),
        Route(from: Self.home, to: Self.other),
        Route(loopingOn: Self.other, lane: RouteLane(index: 1, count: 2)),
      ],
    )
  }

  @Test(arguments: [(-1, 0), (0, 2), (5, 5), (Int.max, Int.min)])
  func `a link that names a rectangle outside the list gets a route with no length`(
    from: Int,
    to: Int,
  ) {
    let links = [Self.link(from, to), Self.link(0, 1)]

    let routing = Self.routing([Self.home, Self.other], links)

    #expect(
      routing.routes == [
        Route(points: [.zero, .zero], labelPoint: .zero),
        Route(from: Self.home, to: Self.other),
      ],
    )
  }

  /// Each is `home`, a rectangle in the way, and the rectangle the link ends at.
  private static let blocked: [[Rect]] = [
    [home, Rect(x: 0, y: 100, width: 100, height: 40), Rect(x: 0, y: 200, width: 100, height: 40)],
    [home, Rect(x: 200, y: 0, width: 100, height: 40), Rect(x: 400, y: 0, width: 100, height: 40)],
    [
      home,
      Rect(x: 100, y: 150, width: 300, height: 40),
      Rect(x: 300, y: 300, width: 100, height: 40),
    ],
    [home, Rect(x: -40, y: 90, width: 400, height: 60), Rect(x: 0, y: 200, width: 100, height: 40)],
    [
      home,
      Rect(x: 150, y: -200, width: 60, height: 500),
      Rect(x: 300, y: 10, width: 100, height: 40),
    ],
    [home, Rect(x: 20, y: 60, width: 60, height: 20), Rect(x: 0, y: 100, width: 100, height: 40)],
  ]

  private static func stretches(of route: Route) -> [Stretch] {
    Stretch.stretches(of: route.points)
  }

  @Test(arguments: blocked)
  func `a link whose way is blocked goes round the rectangle in its way`(frames: [Rect]) throws {
    let direct = Route(from: frames[0], to: frames[2])
    try #require(
      Self.stretches(of: direct).contains { stretch in
        stretch.runs(through: frames[1])
      },
    )

    let route = try #require(Self.routing(frames, [Self.link(0, 2)]).routes.first)

    for stretch in Self.stretches(of: route) {
      #expect(stretch.from.x == stretch.to.x || stretch.from.y == stretch.to.y)
      for frame in frames {
        #expect(!stretch.runs(through: frame), "\(route.points)")
      }
    }
    #expect(try RouteSample.isOnBorder(#require(route.points.first), of: frames[0]))
    #expect(try RouteSample.isOnBorder(#require(route.points.last), of: frames[2]))
  }

  @Test(arguments: blocked)
  func `a route round a rectangle and its reverse lie on the same line`(frames: [Rect]) {
    let there = Self.routing(frames, [Self.link(0, 2)]).routes
    let back = Self.routing(frames, [Self.link(2, 0)]).routes

    let turnedRound = back.map { route in
      Array(route.points.reversed())
    }
    #expect(there.map(\.points) == turnedRound)
    #expect(there.map(\.labelPoint) == back.map(\.labelPoint))
  }

  @Test(arguments: blocked)
  func `a route round a rectangle has its label on its longest stretch`(frames: [Rect]) throws {
    let route = try #require(Self.routing(frames, [Self.link(0, 2)]).routes.first)

    let longest = try #require(
      Self.stretches(of: route).max { first, second in
        Self.length(of: first) < Self.length(of: second)
      },
    )
    let label = Rect(origin: route.labelPoint, size: .zero)
    let line = Rect(origin: longest.from, size: .zero).union(Rect(origin: longest.to, size: .zero))
    #expect(line.union(label) == line)
  }

  private static func length(of stretch: Stretch) -> Double {
    abs(stretch.to.x - stretch.from.x) + abs(stretch.to.y - stretch.from.y)
  }

  @Test(arguments: blocked)
  func `a link goes round an open rectangle in its way as round any other`(frames: [Rect]) {
    let routing = Self.routing(frames, [Self.link(0, 2)], open: [1])

    #expect(routing.routes == Self.routing(frames, [Self.link(0, 2)]).routes)
  }

  @Test
  func `a link with no way round keeps the route of the rule for two rectangles`() {
    let end = Rect(x: 300, y: 0, width: 100, height: 40)
    let walls = [
      Rect(x: 280, y: -20, width: 20, height: 80),
      Rect(x: 400, y: -20, width: 20, height: 80),
      Rect(x: 280, y: -40, width: 140, height: 20),
      Rect(x: 280, y: 60, width: 140, height: 20),
    ]

    let routing = Self.routing([Self.home, end] + walls, [Self.link(0, 1)])

    #expect(routing.routes == [Route(from: Self.home, to: end)])
  }

  @Test
  func `a link between rectangles with nothing in the way is not moved by rectangles nearby`() {
    let nearby = [
      Rect(x: 0, y: 100, width: 100, height: 40),
      Rect(x: 150, y: -100, width: 100, height: 40),
    ]

    let routing = Self.routing([Self.home, Self.other] + nearby, [Self.link(0, 1)])

    #expect(routing.routes == [Route(from: Self.home, to: Self.other)])
  }
}
