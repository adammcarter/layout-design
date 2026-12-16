import CoreGeometry
import Testing

struct PointTests {
  @Test
  func `zero is the origin`() {
    #expect(Point.zero == Point(x: 0, y: 0))
  }

  @Test
  func `equal coordinates make equal points`() {
    #expect(Point(x: 1.5, y: -2) == Point(x: 1.5, y: -2))
    #expect(Point(x: 1.5, y: -2) != Point(x: -2, y: 1.5))
  }

  @Test
  func `equal points hash alike`() {
    let points: Set = [
      Point(x: 3, y: 4),
      Point(x: 3, y: 4),
    ]

    #expect(points.count == 1)
  }
}
