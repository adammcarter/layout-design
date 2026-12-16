import CoreGeometry
import CoreLayout
import Testing

struct RoutingSpreadingTests {
  private static let home = RouteSample.home

  /// `home` with three rectangles under it: to the left, straight below, and to the right.
  private static let fan = [
    home,
    Rect(x: -200, y: 200, width: 100, height: 40),
    Rect(x: 0, y: 200, width: 100, height: 40),
    Rect(x: 200, y: 200, width: 100, height: 40),
  ]

  /// `home`, a rectangle under it, and one under that.
  private static let column = [
    home,
    Rect(x: 0, y: 100, width: 100, height: 40),
    Rect(x: 0, y: 200, width: 100, height: 40),
  ]

  /// Rectangles and links whose routes by the rule would share a line.
  private static let crowded: [([Rect], [RoutingLink])] = [
    (fan, [link(0, 3), link(0, 1), link(0, 2)]),
    (fan, [link(3, 0), link(1, 0), link(2, 0)]),
    (fan, [link(0, 1), link(3, 0), link(0, 2), link(2, 0)]),
    (column, [link(0, 2), link(2, 0)]),
    (column, [link(0, 2), link(0, 1), link(1, 2), link(2, 0)]),
    (
      [
        home,
        Rect(x: 300, y: -150, width: 100, height: 40),
        Rect(x: 300, y: 0, width: 100, height: 40),
        Rect(x: 300, y: 150, width: 100, height: 40),
      ],
      [link(0, 3), link(0, 1), link(0, 2)],
    ),
    (
      [
        home,
        Rect(x: 200, y: 150, width: 100, height: 40),
        Rect(x: 350, y: 300, width: 100, height: 40),
      ],
      [link(0, 2), link(0, 1)],
    ),
  ]

  private static func link(
    _ from: Int,
    _ to: Int,
  ) -> RoutingLink {
    RoutingLink(from: from, to: to)
  }

  private static func routes(
    _ frames: [Rect],
    _ links: [RoutingLink],
  ) -> [Route] {
    Routing(
      of: frames.map { frame in
        RoutingBox(frame: frame)
      },
      joinedBy: links,
    ).routes
  }

  private static func score(
    _ frames: [Rect],
    _ links: [RoutingLink],
  ) -> RouteScore {
    RouteScore(
      frames: frames,
      links: links.map { link in
        SampleLink(from: link.from, to: link.to, label: link.label)
      },
      routes: routes(frames, links),
    )
  }

  @Test
  func `links that leave one side for different rectangles leave it 16 apart, in order`() {
    let routes = Self.routes(Self.fan, [Self.link(0, 3), Self.link(0, 1), Self.link(0, 2)])

    #expect(routes.map(\.points) == [
      [Point(x: 66, y: 40), Point(x: 66, y: 120), Point(x: 250, y: 120), Point(x: 250, y: 200)],
      [Point(x: 34, y: 40), Point(x: 34, y: 120), Point(x: -150, y: 120), Point(x: -150, y: 200)],
      [Point(x: 50, y: 40), Point(x: 50, y: 200)],
    ])
  }

  @Test
  func `links that reach one side from different rectangles reach it 16 apart`() {
    let routes = Self.routes(Self.fan, [Self.link(3, 0), Self.link(1, 0), Self.link(2, 0)])

    #expect(routes.map(\.points) == [
      [Point(x: 250, y: 200), Point(x: 250, y: 120), Point(x: 66, y: 120), Point(x: 66, y: 40)],
      [Point(x: -150, y: 200), Point(x: -150, y: 120), Point(x: 34, y: 120), Point(x: 34, y: 40)],
      [Point(x: 50, y: 200), Point(x: 50, y: 40)],
    ])
  }

  @Test
  func `a side too short for its links at 16 apart holds them closer, clear of its corners`() {
    var frames = Self.fan
    frames[0] = Rect(x: 30, y: 0, width: 40, height: 40)

    let routes = Self.routes(frames, [Self.link(0, 3), Self.link(0, 1), Self.link(0, 2)])

    #expect(routes.map(\.points.first) == [
      Point(x: 62, y: 40),
      Point(x: 38, y: 40),
      Point(x: 50, y: 40),
    ])
  }

  @Test
  func `links that go round the same rectangle run side by side, one inside the other`() {
    let routes = Self.routes(Self.column, [Self.link(0, 2), Self.link(2, 0)])

    #expect(routes.map(\.points) == [
      [Point(x: 100, y: 28), Point(x: 116, y: 28), Point(x: 116, y: 212), Point(x: 100, y: 212)],
      [Point(x: 100, y: 228), Point(x: 132, y: 228), Point(x: 132, y: 12), Point(x: 100, y: 12)],
    ])
  }

  @Test(arguments: crowded)
  func `links that would share a line run apart and do not cross`(
    frames: [Rect],
    links: [RoutingLink],
  ) {
    let score = Self.score(frames, links)

    #expect(score.sharedStretches == 0)
    #expect(score.crossings == 0)
    #expect(score.throughBoxes == 0)
  }

  @Test(arguments: crowded)
  func `links moved apart still run across or down, from border to border`(
    frames: [Rect],
    links: [RoutingLink],
  ) throws {
    for (link, route) in zip(links, Self.routes(frames, links)) {
      for stretch in Stretch.stretches(of: route.points) {
        #expect(stretch.from.x == stretch.to.x || stretch.from.y == stretch.to.y)
      }
      #expect(try RouteSample.isOnBorder(#require(route.points.first), of: frames[link.from]))
      #expect(try RouteSample.isOnBorder(#require(route.points.last), of: frames[link.to]))
    }
  }

  @Test(arguments: RouteSample.apart)
  func `links between the same two rectangles stay apart and uncrossed`(other: Rect) {
    let score = Self.score(
      [Self.home, other],
      [Self.link(0, 1), Self.link(1, 0), Self.link(0, 1)],
    )

    #expect(score.sharedStretches == 0)
    #expect(score.crossings == 0)
  }

  @Test(arguments: crowded)
  func `a link and its reverse get the same lines whichever is asked for`(
    frames: [Rect],
    links: [RoutingLink],
  ) {
    let turned = links.map { link in
      RoutingLink(from: link.to, to: link.from)
    }

    let there = Self.routes(frames, links).map(\.points)
    let back = Self.routes(frames, turned).map { route in
      Array(route.points.reversed())
    }

    #expect(there == back)
  }
}
