import CoreGeometry
import CoreLayout
import Testing

struct RouteLoopTests {
  @Test
  func `a loop leaves by the top and comes back by the right side, round the corner`() {
    let rect = Rect(x: 0, y: 0, width: 100, height: 80)

    let route = Route(loopingOn: rect)

    #expect(
      route.points == [
        Point(x: 76, y: 0),
        Point(x: 76, y: -24),
        Point(x: 124, y: -24),
        Point(x: 124, y: 24),
        Point(x: 100, y: 24),
      ],
    )
    #expect(route.labelPoint == Point(x: 100, y: -24))
  }

  @Test
  func `a second loop on the same rectangle runs outside the first`() {
    let rect = Rect(x: 0, y: 0, width: 100, height: 80)

    let route = Route(loopingOn: rect, lane: RouteLane(index: 1, count: 2))

    #expect(
      route.points == [
        Point(x: 60, y: 0),
        Point(x: 60, y: -40),
        Point(x: 140, y: -40),
        Point(x: 140, y: 40),
        Point(x: 100, y: 40),
      ],
    )
  }

  @Test
  func `a loop on a small rectangle leaves and comes back no further than its middle`() {
    let rect = Rect(x: 0, y: 0, width: 30, height: 20)

    let route = Route(loopingOn: rect)

    #expect(route.points.first == Point(x: 15, y: 0))
    #expect(route.points.last == Point(x: 30, y: 10))
  }
}
