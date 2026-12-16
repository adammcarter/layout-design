import CoreGeometry
import CoreLayout
import Testing

struct RouteBetweenTests {
  private static let home = RouteSample.home

  @Test(
    arguments: [
      (
        Rect(x: 200, y: 0, width: 100, height: 40),
        [Point(x: 100, y: 20), Point(x: 200, y: 20)],
        Point(x: 150, y: 20),
      ),
      (
        Rect(x: 0, y: 100, width: 100, height: 40),
        [Point(x: 50, y: 40), Point(x: 50, y: 100)],
        Point(x: 50, y: 70),
      ),
      (
        Rect(x: -300, y: 0, width: 100, height: 40),
        [Point(x: 0, y: 20), Point(x: -200, y: 20)],
        Point(x: -100, y: 20),
      ),
      (
        Rect(x: 20, y: -200, width: 60, height: 40),
        [Point(x: 50, y: 0), Point(x: 50, y: -160)],
        Point(x: 50, y: -80),
      ),
    ],
  )
  func `rectangles in line are joined by one straight stretch between facing sides`(
    other: Rect,
    points: [Point],
    labelPoint: Point,
  ) {
    let route = Route(from: Self.home, to: other)

    #expect(route.points == points)
    #expect(route.labelPoint == labelPoint)
  }

  @Test(
    arguments: [
      (
        Rect(x: 200, y: 100, width: 100, height: 40),
        [
          Point(x: 100, y: 20),
          Point(x: 150, y: 20),
          Point(x: 150, y: 120),
          Point(x: 200, y: 120),
        ],
        Point(x: 150, y: 70),
      ),
      (
        Rect(x: 200, y: 300, width: 100, height: 40),
        [
          Point(x: 50, y: 40),
          Point(x: 50, y: 170),
          Point(x: 250, y: 170),
          Point(x: 250, y: 300),
        ],
        Point(x: 150, y: 170),
      ),
      (
        Rect(x: 300, y: 100, width: 100, height: 40),
        [
          Point(x: 100, y: 20),
          Point(x: 200, y: 20),
          Point(x: 200, y: 120),
          Point(x: 300, y: 120),
        ],
        Point(x: 150, y: 20),
      ),
      (
        Rect(x: 200, y: 140, width: 100, height: 40),
        [
          Point(x: 100, y: 20),
          Point(x: 150, y: 20),
          Point(x: 150, y: 160),
          Point(x: 200, y: 160),
        ],
        Point(x: 150, y: 90),
      ),
    ],
  )
  func `rectangles out of line are joined across the wider gap, bending half way`(
    other: Rect,
    points: [Point],
    labelPoint: Point,
  ) {
    let route = Route(from: Self.home, to: other)

    #expect(route.points == points)
    #expect(route.labelPoint == labelPoint)
  }

  @Test(
    arguments: [
      (
        Rect(x: 200, y: 10, width: 100, height: 60),
        [Point(x: 100, y: 25), Point(x: 200, y: 25)],
      ),
      (
        Rect(x: 200, y: -10, width: 100, height: 100),
        [Point(x: 100, y: 20), Point(x: 200, y: 20)],
      ),
      (
        Rect(x: 60, y: 100, width: 100, height: 40),
        [Point(x: 80, y: 40), Point(x: 80, y: 100)],
      ),
    ],
  )
  func `sides that partly face each other are joined straight through the middle of that part`(
    other: Rect,
    points: [Point],
  ) {
    #expect(Route(from: Self.home, to: other).points == points)
  }

  @Test
  func `sides that face each other only near their corners are joined with a bend`() {
    let other = Rect(x: 200, y: 30, width: 100, height: 40)

    let route = Route(from: Self.home, to: other)

    #expect(
      route.points == [
        Point(x: 100, y: 20),
        Point(x: 150, y: 20),
        Point(x: 150, y: 50),
        Point(x: 200, y: 50),
      ],
    )
  }

  @Test(arguments: RouteSample.apart, RouteSample.lanes)
  func `a route and its reverse lie on the same line`(
    other: Rect,
    lane: RouteLane,
  ) {
    let there = Route(from: Self.home, to: other, lane: lane)
    let back = Route(from: other, to: Self.home, lane: lane)

    #expect(back.points == there.points.reversed())
    #expect(back.labelPoint == there.labelPoint)
  }

  @Test(arguments: RouteSample.apart, RouteSample.lanes)
  func `every stretch runs straight across or straight down, from border to border`(
    other: Rect,
    lane: RouteLane,
  ) throws {
    let route = Route(from: Self.home, to: other, lane: lane)

    for stretch in RouteSample.stretches(of: route) {
      #expect(stretch.from.x == stretch.to.x || stretch.from.y == stretch.to.y)
    }
    #expect(try RouteSample.isOnBorder(#require(route.points.first), of: Self.home))
    #expect(try RouteSample.isOnBorder(#require(route.points.last), of: other))
  }

  @Test
  func `one rectangle inside another is joined to the outer one's nearest side`() {
    let outer = Rect(x: 0, y: 0, width: 200, height: 100)
    let inner = Rect(x: 40, y: 40, width: 50, height: 20)

    let out = Route(from: inner, to: outer)
    let back = Route(from: outer, to: inner)

    #expect(out.points == [Point(x: 65, y: 60), Point(x: 65, y: 100)])
    #expect(out.labelPoint == Point(x: 65, y: 80))
    #expect(back.points == out.points.reversed())
  }

  @Test
  func `overlapping rectangles are still joined between their facing sides`() {
    let other = Rect(x: 50, y: 30, width: 100, height: 40)

    let route = Route(from: Self.home, to: other)

    #expect(
      route.points == [
        Point(x: 100, y: 20),
        Point(x: 75, y: 20),
        Point(x: 75, y: 50),
        Point(x: 50, y: 50),
      ],
    )
  }

  @Test(
    arguments: [
      Rect(x: 0, y: 0, width: 100, height: 40),
      Rect(x: 100, y: 0, width: 100, height: 40),
    ],
  )
  func `a route with no length still has two points`(other: Rect) {
    let route = Route(from: Self.home, to: other)

    #expect(route.points.count == 2)
    #expect(route.points.first == route.points.last)
  }
}
