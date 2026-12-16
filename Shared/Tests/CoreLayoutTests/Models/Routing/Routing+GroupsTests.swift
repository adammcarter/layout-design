import CoreGeometry
import CoreLayout
import Testing

struct RoutingGroupsTests {
  private static let home = RouteSample.home
  private static let far = Rect(x: 400, y: 0, width: 100, height: 40)

  /// Lies between `home` and `far`, over neither.
  private static let between = Rect(x: 200, y: -50, width: 100, height: 140)

  /// Lies round `far`.
  private static let round = Rect(x: 350, y: -50, width: 200, height: 140)

  private static func solid(
    _ frame: Rect,
    in container: Int? = nil,
  ) -> RoutingBox {
    RoutingBox(frame: frame, container: container)
  }

  private static func open(
    _ frame: Rect,
    in container: Int? = nil,
  ) -> RoutingBox {
    RoutingBox(frame: frame, isOpen: true, container: container)
  }

  private static func routes(
    _ boxes: [RoutingBox],
    from: Int,
    to: Int,
  ) -> [Route] {
    Routing(of: boxes, joinedBy: [RoutingLink(from: from, to: to)]).routes
  }

  /// The routes between `home` and `far` with `between` as a rectangle like any other.
  private static var roundBetween: [Route] {
    routes([solid(home), solid(between), solid(far)], from: 0, to: 2)
  }

  @Test
  func `a link goes round an open rectangle that holds neither of its ends`() {
    let routes = Self.routes(
      [Self.solid(Self.home), Self.open(Self.between), Self.solid(Self.far)],
      from: 0,
      to: 2,
    )

    #expect(routes == Self.roundBetween)
    #expect(routes != [Route(from: Self.home, to: Self.far)])
  }

  @Test
  func `a link runs straight into an open rectangle that holds its end`() {
    let boxes = [Self.solid(Self.home), Self.open(Self.round), Self.solid(Self.far, in: 1)]

    #expect(Self.routes(boxes, from: 0, to: 2) == [Route(from: Self.home, to: Self.far)])
    #expect(Self.routes(boxes, from: 2, to: 0) == [Route(from: Self.far, to: Self.home)])
  }

  @Test
  func `a link that ends on an open rectangle runs straight to it`() {
    let boxes = [Self.solid(Self.home), Self.open(Self.round), Self.solid(Self.far, in: 1)]

    #expect(Self.routes(boxes, from: 0, to: 1) == [Route(from: Self.home, to: Self.round)])
  }

  // In the three tests below `between` is in the way, so the link has to find a way round it.
  // A link shut out of a rectangle that holds its end finds none and keeps the straight route,
  // which is how these tell "open to this link" from "closed, with no way round".

  @Test
  func `a link goes round what is in its way and into the open rectangle that holds its end`() {
    let boxes = [
      Self.solid(Self.home),
      Self.open(Self.round),
      Self.solid(Self.far, in: 1),
      Self.solid(Self.between),
    ]

    #expect(Self.routes(boxes, from: 0, to: 2) == Self.roundBetween)
  }

  @Test
  func `a link goes into every open rectangle that holds its end, however deep`() {
    let boxes = [
      Self.solid(Self.home),
      Self.open(Rect(x: 330, y: -90, width: 240, height: 220)),
      Self.open(Self.round, in: 1),
      Self.solid(Self.far, in: 2),
      Self.solid(Self.between),
    ]

    #expect(Self.routes(boxes, from: 0, to: 3) == Self.roundBetween)
  }

  @Test
  func `a link between boxes of two open rectangles goes out of one and into the other`() {
    let boxes = [
      Self.open(Rect(x: -20, y: -50, width: 140, height: 140)),
      Self.solid(Self.home, in: 0),
      Self.open(Self.round),
      Self.solid(Self.far, in: 2),
      Self.solid(Self.between),
    ]

    #expect(Self.routes(boxes, from: 1, to: 3) == Self.roundBetween)
  }

  @Test
  func `links that different open rectangles are closed to each go round their own`() {
    let boxes = [
      Self.solid(Self.home),
      Self.open(Self.round),
      Self.solid(Self.far, in: 1),
      Self.solid(Self.between),
      Self.solid(Rect(x: 400, y: -200, width: 100, height: 40)),
      Self.solid(Rect(x: 400, y: 200, width: 100, height: 40)),
    ]
    let links = [RoutingLink(from: 4, to: 5), RoutingLink(from: 0, to: 2)]

    let routes = Routing(of: boxes, joinedBy: links).routes

    #expect(routes.last?.points.count ?? 0 > 2)
    #expect(routes.first?.points.count ?? 0 > 2)
  }

  @Test
  func `a link between two boxes of an open rectangle goes round another inside it`() {
    let boxes = [
      Self.open(Rect(x: -50, y: -150, width: 600, height: 340)),
      Self.solid(Self.home, in: 0),
      Self.open(Self.between, in: 0),
      Self.solid(Self.far, in: 0),
    ]

    #expect(Self.routes(boxes, from: 1, to: 3) == Self.roundBetween)
  }

  @Test
  func `what holds a rectangle is what it names, not where it lies`() {
    let boxes = [Self.solid(Self.home, in: 1), Self.open(Self.between), Self.solid(Self.far)]

    #expect(Self.routes(boxes, from: 0, to: 2) == [Route(from: Self.home, to: Self.far)])
  }

  @Test(arguments: [[0, nil], [9, nil], [-1, nil], [1, 0]] as [[Int?]])
  func `a container that names no rectangle, its own or a loop is taken as none`(
    containers: [Int?],
  ) {
    let boxes = [
      Self.solid(Self.home, in: containers[0]),
      Self.open(Self.between, in: containers[1]),
      Self.solid(Self.far),
    ]

    #expect(Self.routes(boxes, from: 0, to: 2) == Self.roundBetween)
  }

  @Test
  func `a link with no way round open rectangles keeps the route of the rule`() {
    let end = Rect(x: 300, y: 0, width: 100, height: 40)
    let walls = [
      Rect(x: 280, y: -20, width: 20, height: 80),
      Rect(x: 400, y: -20, width: 20, height: 80),
      Rect(x: 280, y: -40, width: 140, height: 20),
      Rect(x: 280, y: 60, width: 140, height: 20),
    ]

    let routes = Self.routes(
      [Self.solid(Self.home), Self.solid(end)] + walls.map { wall in
        Self.open(wall)
      },
      from: 0,
      to: 1,
    )

    #expect(routes == [Route(from: Self.home, to: end)])
  }
}
