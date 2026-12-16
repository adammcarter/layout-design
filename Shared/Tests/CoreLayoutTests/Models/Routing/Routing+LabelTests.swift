import CoreGeometry
import CoreLayout
import Testing

struct RoutingLabelTests {
  private static let home = RouteSample.home
  private static let label = Size(width: 60, height: 22)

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

  /// A wide rectangle with two side by side under it, 70 below.
  private static let pair = [
    Rect(x: 0, y: 0, width: 200, height: 40),
    Rect(x: -10, y: 110, width: 100, height: 40),
    Rect(x: 110, y: 110, width: 100, height: 40),
  ]

  /// Rectangles and labelled links whose labels would lie over something where the rule
  /// for one route puts them.
  private static let crowded: [([Rect], [RoutingLink])] = [
    (fan, [link(0, 3), link(0, 1), link(0, 2)]),
    (fan, [link(3, 0), link(1, 0), link(2, 0)]),
    (column, [link(0, 2, Size(width: 80, height: 22)), link(0, 1), link(1, 2)]),
    (pair, [link(0, 1, Size(width: 120, height: 22)), link(0, 2, Size(width: 120, height: 22))]),
    (
      [home, Rect(x: 0, y: 200, width: 100, height: 40)],
      [link(0, 1, Size(width: 60, height: 60)), link(1, 0, Size(width: 60, height: 60))],
    ),
  ]

  private static func link(
    _ from: Int,
    _ to: Int,
    _ label: Size = label,
  ) -> RoutingLink {
    RoutingLink(from: from, to: to, label: label)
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

  @Test(arguments: RouteSample.apart)
  func `a label with nothing under it stays where the rule for one route puts it`(other: Rect) {
    let small = Size(width: 30, height: 14)

    let routes = Self.routes([Self.home, other], [Self.link(0, 1, small)])

    #expect(routes.map(\.labelPoint) == [Route(from: Self.home, to: other).labelPoint])
  }

  @Test
  func `a label moves along its route, off the lines of other routes`() {
    let links = [
      RoutingLink(from: 0, to: 3),
      RoutingLink(from: 0, to: 1),
      Self.link(0, 2),
    ]

    let routes = Self.routes(Self.fan, links)

    #expect(routes[2].points == [Point(x: 50, y: 40), Point(x: 50, y: 200)])
    #expect(routes[2].labelPoint == Point(x: 50, y: 135))
    #expect(Self.score(Self.fan, links).labelsOverLines == 0)
  }

  @Test
  func `a label moves along its route, off a rectangle`() {
    let links = [Self.link(0, 2, Size(width: 80, height: 22))]

    let routes = Self.routes(Self.column, links)

    #expect(routes.map(\.labelPoint) == [Point(x: 124, y: 155)])
    #expect(Self.score(Self.column, links).labelsOverBoxes == 0)
  }

  @Test
  func `a label moves along its route, off a label placed before it`() {
    let tall = Size(width: 60, height: 60)
    let frames = [Self.home, Rect(x: 0, y: 200, width: 100, height: 40)]
    let links = [Self.link(0, 1, tall), Self.link(1, 0, tall)]

    let routes = Self.routes(frames, links)

    #expect(routes.map(\.labelPoint.x) == [42, 58])
    #expect(routes[1].labelPoint.y == 158)
    #expect(Self.score(frames, links).labelsOverLabels == 0)
  }

  @Test
  func `a label placed before makes room where a later label has none`() {
    let wide = Size(width: 120, height: 22)
    let links = [Self.link(0, 1, wide), Self.link(0, 2, wide)]

    let routes = Self.routes(Self.pair, links)

    #expect(routes.map(\.labelPoint) == [Point(x: 45, y: 55), Point(x: 155, y: 87)])
    #expect(Self.score(Self.pair, links).labelsOverLabels == 0)
  }

  @Test
  func `a label with no room to be clear takes the spot where it lies over least`() {
    let wide = Size(width: 120, height: 22)
    var frames = Self.pair
    frames[1] = Rect(x: -10, y: 80, width: 100, height: 40)
    frames[2] = Rect(x: 110, y: 80, width: 100, height: 40)
    let links = [Self.link(0, 1, wide), Self.link(0, 2, wide)]

    let score = Self.score(frames, links)

    #expect(score.labelsOverLabels == 1)
    #expect(score.labelsOverBoxes == 0)
  }

  @Test(arguments: crowded)
  func `labels with room lie over no label and no rectangle`(
    frames: [Rect],
    links: [RoutingLink],
  ) {
    let score = Self.score(frames, links)

    #expect(score.labelsOverLabels == 0)
    #expect(score.labelsOverBoxes == 0)
  }

  @Test(arguments: crowded)
  func `every label is centred on its own route`(
    frames: [Rect],
    links: [RoutingLink],
  ) {
    for route in Self.routes(frames, links) {
      let isOnRoute = Stretch.stretches(of: route.points).contains { stretch in
        let line = Rect(origin: stretch.from, size: .zero)
          .union(Rect(origin: stretch.to, size: .zero))
        return line.contains(route.labelPoint)
      }
      #expect(isOnRoute, "\(route.labelPoint) off \(route.points)")
    }
  }

  /// `home` and a rectangle below it and to the right, too near for a wide label to sit
  /// anywhere on the stepped route between them.
  private static let near = [home, Rect(x: 160, y: 60, width: 100, height: 40)]
  private static let wide = Size(width: 120, height: 22)

  @Test
  func `a link whose label has no room on the stepped route takes one corner instead`() {
    let links = [Self.link(0, 1, Self.wide)]

    let routes = Self.routes(Self.near, links)

    #expect(routes[0].points == [Point(x: 100, y: 20), Point(x: 210, y: 20), Point(x: 210, y: 60)])
    #expect(routes[0].labelPoint == Point(x: 210, y: 35))
    #expect(Self.score(Self.near, links).labelsOverBoxes == 0)
  }

  @Test
  func `a link and its reverse take the same corner`() {
    let routes = Self.routes(Self.near, [Self.link(1, 0, Self.wide)])

    #expect(routes[0].points == [Point(x: 210, y: 60), Point(x: 210, y: 20), Point(x: 100, y: 20)])
  }

  @Test(arguments: [Size.zero, Size(width: 40, height: 14)])
  func `a link with no label, or one with room, keeps the stepped route`(label: Size) {
    let routes = Self.routes(Self.near, [Self.link(0, 1, label)])

    #expect(
      routes[0].points == [
        Point(x: 100, y: 20),
        Point(x: 130, y: 20),
        Point(x: 130, y: 80),
        Point(x: 160, y: 80),
      ],
    )
  }

  @Test
  func `a corner that would run through another rectangle is not taken`() {
    let frames = Self.near + [Rect(x: 190, y: 0, width: 40, height: 30)]
    let links = [Self.link(0, 1, Self.wide)]

    let routes = Self.routes(frames, links)

    #expect(routes[0].points == [Point(x: 50, y: 40), Point(x: 50, y: 80), Point(x: 160, y: 80)])
    #expect(Self.score(frames, links).labelsOverBoxes == 0)
  }

  @Test
  func `with no room on a corner either, the stepped route stays`() {
    let routes = Self.routes(Self.near, [Self.link(0, 1, Size(width: 300, height: 22))])

    #expect(routes[0].points.count == 4)
  }

  @Test
  func `a link with no label keeps the spot the rule for one route gives it`() {
    let links = [RoutingLink(from: 0, to: 2), Self.link(0, 1), Self.link(0, 3)]

    let routes = Self.routes(Self.fan, links)

    #expect(routes[0].labelPoint == Point(x: 50, y: 120))
  }
}
