import CoreGeometry
import CoreLayout
import Testing

struct RouteLaneTests {
  private static let home = RouteSample.home

  @Test(
    arguments: [
      (0, [Point(x: 100, y: 12), Point(x: 400, y: 12)], Point(x: 200, y: 12)),
      (1, [Point(x: 100, y: 28), Point(x: 400, y: 28)], Point(x: 300, y: 28)),
    ],
  )
  func `two routes between the same rectangles run side by side with staggered labels`(
    index: Int,
    points: [Point],
    labelPoint: Point,
  ) {
    let other = Rect(x: 400, y: 0, width: 100, height: 40)

    let route = Route(from: Self.home, to: other, lane: RouteLane(index: index, count: 2))

    #expect(route.points == points)
    #expect(route.labelPoint == labelPoint)
  }

  @Test
  func `the middle one of three routes runs where a lone route would`() {
    let other = RouteSample.apart[1]

    let middle = Route(from: Self.home, to: other, lane: RouteLane(index: 1, count: 3))

    #expect(middle == Route(from: Self.home, to: other))
  }

  @Test(arguments: RouteSample.apart)
  func `routes in different lanes never cross or run along each other`(other: Rect) {
    let first = Route(from: Self.home, to: other, lane: RouteLane(index: 0, count: 2))
    let second = Route(from: other, to: Self.home, lane: RouteLane(index: 1, count: 2))

    for firstStretch in RouteSample.stretches(of: first) {
      for secondStretch in RouteSample.stretches(of: second) {
        #expect(!RouteSample.overlap(firstStretch, secondStretch))
      }
    }
  }

  @Test
  func `a lane never leaves a side closer to its corner than the clearance`() {
    let short = Rect(x: 0, y: 0, width: 100, height: 20)
    let other = Rect(x: 200, y: 0, width: 100, height: 20)

    let route = Route(from: short, to: other, lane: RouteLane(index: 0, count: 4))

    #expect(route.points == [Point(x: 100, y: 8), Point(x: 200, y: 8)])
  }

  @Test(
    arguments: [
      (RouteLane(index: 5, count: 2), RouteLane(index: 1, count: 2)),
      (RouteLane(index: -1, count: 2), RouteLane(index: 0, count: 2)),
      (RouteLane(index: 0, count: 0), RouteLane.only),
    ],
  )
  func `a lane out of range is read as the nearest one in range`(
    lane: RouteLane,
    nearest: RouteLane,
  ) {
    let other = RouteSample.apart[1]

    #expect(
      Route(from: Self.home, to: other, lane: lane)
        == Route(from: Self.home, to: other, lane: nearest),
    )
  }
}
