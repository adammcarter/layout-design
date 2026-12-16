import CoreGeometry
import Testing

struct StretchTests {
  private static let box = Rect(x: 100, y: 100, width: 100, height: 40)

  private static func stretch(
    _ fromX: Double,
    _ fromY: Double,
    _ toX: Double,
    _ toY: Double,
  ) -> Stretch {
    Stretch(from: Point(x: fromX, y: fromY), to: Point(x: toX, y: toY))
  }

  @Test(
    arguments: [
      (stretch(0, 120, 300, 120), true),
      (stretch(300, 120, 0, 120), true),
      (stretch(150, 0, 150, 300), true),
      (stretch(150, 120, 150, 300), true),
      (stretch(0, 120, 150, 120), true),
      (stretch(0, 0, 300, 240), true),
      (stretch(0, 100, 300, 100), false),
      (stretch(200, 0, 200, 300), false),
      (stretch(0, 120, 100, 120), false),
      (stretch(150, 140, 150, 300), false),
      (stretch(0, 99, 300, 99), false),
      (stretch(0, 120, 60, 120), false),
      (stretch(150, 120, 150, 120), true),
      (stretch(100, 100, 100, 100), false),
    ],
  )
  func `a stretch runs through a box when it passes its inside, not along or onto its border`(
    stretch: Stretch,
    runsThrough: Bool,
  ) {
    #expect(stretch.runs(through: Self.box) == runsThrough)
  }

  @Test
  func `nothing runs through a box with no inside`() {
    let line = Rect(x: 100, y: 100, width: 100, height: 0)

    #expect(!Self.stretch(150, 0, 150, 300).runs(through: line))
  }

  @Test(
    arguments: [
      (stretch(0, 50, 100, 50), stretch(60, 50, 200, 50), true),
      (stretch(100, 50, 0, 50), stretch(60, 50, 200, 50), true),
      (stretch(0, 50, 100, 50), stretch(20, 50, 40, 50), true),
      (stretch(50, 0, 50, 100), stretch(50, 60, 50, 200), true),
      (stretch(0, 50, 100, 50), stretch(100, 50, 200, 50), false),
      (stretch(0, 50, 100, 50), stretch(120, 50, 200, 50), false),
      (stretch(0, 50, 100, 50), stretch(0, 66, 100, 66), false),
      (stretch(0, 50, 100, 50), stretch(50, 0, 50, 100), false),
      (stretch(0, 50, 100, 50), stretch(0, 50.25, 100, 50.25), true),
      (stretch(0, 0, 100, 100), stretch(0, 0, 100, 100), false),
      (stretch(50, 50, 50, 50), stretch(0, 50, 100, 50), false),
    ],
  )
  func `stretches run along each other when they share more than a point of one line`(
    first: Stretch,
    second: Stretch,
    runsAlong: Bool,
  ) {
    #expect(first.runs(along: second) == runsAlong)
    #expect(second.runs(along: first) == runsAlong)
  }

  @Test(
    arguments: [
      (stretch(0, 50, 100, 50), stretch(50, 0, 50, 100), true),
      (stretch(100, 50, 0, 50), stretch(50, 100, 50, 0), true),
      (stretch(0, 50, 100, 50), stretch(50, 50, 50, 100), false),
      (stretch(0, 50, 100, 50), stretch(100, 0, 100, 100), false),
      (stretch(0, 50, 100, 50), stretch(150, 0, 150, 100), false),
      (stretch(0, 50, 100, 50), stretch(0, 60, 100, 60), false),
      (stretch(0, 50, 100, 50), stretch(50, 50, 50, 50), false),
      (stretch(0, 0, 100, 100), stretch(0, 100, 100, 0), false),
    ],
  )
  func `a stretch across and a stretch down cross when each passes through the other`(
    first: Stretch,
    second: Stretch,
    crosses: Bool,
  ) {
    #expect(first.crosses(second) == crosses)
    #expect(second.crosses(first) == crosses)
  }

  @Test
  func `a path's stretches run corner to corner, in order`() {
    let points = [Point(x: 0, y: 0), Point(x: 0, y: 50), Point(x: 80, y: 50)]

    #expect(
      Stretch.stretches(of: points) == [Self.stretch(0, 0, 0, 50), Self.stretch(0, 50, 80, 50)],
    )
    #expect(Stretch.stretches(of: [Point.zero]).isEmpty)
  }
}
