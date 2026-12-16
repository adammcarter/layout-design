import CoreBehaviour
import CoreGeometry
import Testing

struct SceneLinkDotTests {
  @Test(arguments: [
    (HandleEdge.right, 18.0, Point(x: 118, y: 50)),
    (.bottom, 18, Point(x: 100, y: 68)),
    (.right, 180, Point(x: 280, y: 50)),
    (.bottom, 4.5, Point(x: 100, y: 54.5)),
  ])
  func `the centre stands the distance straight out from the side`(
    side: HandleEdge,
    distance: Double,
    expected: Point,
  ) throws {
    let dot = try SceneLinkDot(
      shape: Sample.identifier("a"),
      anchor: Point(x: 100, y: 50),
      side: side,
    )

    #expect(dot.centre(outBy: distance) == expected)
  }
}
