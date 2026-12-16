import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct CanvasSessionResizingTests {
  /// One handle dragged by a travel, and the frame box `a` should then have.
  struct Case: Sendable, CustomTestStringConvertible {
    let edge: HandleEdge
    let travel: Point
    let expected: Rect

    var testDescription: String {
      "\(edge) by (\(travel.x), \(travel.y))"
    }
  }

  /// Every handle of `ResizeSample.frame` (100, 100, 200 by 100) dragged by (30, 20) and by
  /// (-30, -20).
  static let travels = [
    Case(
      edge: .topLeft,
      travel: Point(x: 30, y: 20),
      expected: Rect(x: 130, y: 120, width: 170, height: 80),
    ),
    Case(
      edge: .top,
      travel: Point(x: 30, y: 20),
      expected: Rect(x: 100, y: 120, width: 200, height: 80),
    ),
    Case(
      edge: .topRight,
      travel: Point(x: 30, y: 20),
      expected: Rect(x: 100, y: 120, width: 230, height: 80),
    ),
    Case(
      edge: .right,
      travel: Point(x: 30, y: 20),
      expected: Rect(x: 100, y: 100, width: 230, height: 100),
    ),
    Case(
      edge: .bottomRight,
      travel: Point(x: 30, y: 20),
      expected: Rect(x: 100, y: 100, width: 230, height: 120),
    ),
    Case(
      edge: .bottom,
      travel: Point(x: 30, y: 20),
      expected: Rect(x: 100, y: 100, width: 200, height: 120),
    ),
    Case(
      edge: .bottomLeft,
      travel: Point(x: 30, y: 20),
      expected: Rect(x: 130, y: 100, width: 170, height: 120),
    ),
    Case(
      edge: .left,
      travel: Point(x: 30, y: 20),
      expected: Rect(x: 130, y: 100, width: 170, height: 100),
    ),
    Case(
      edge: .topLeft,
      travel: Point(x: -30, y: -20),
      expected: Rect(x: 70, y: 80, width: 230, height: 120),
    ),
    Case(
      edge: .top,
      travel: Point(x: -30, y: -20),
      expected: Rect(x: 100, y: 80, width: 200, height: 120),
    ),
    Case(
      edge: .topRight,
      travel: Point(x: -30, y: -20),
      expected: Rect(x: 100, y: 80, width: 170, height: 120),
    ),
    Case(
      edge: .right,
      travel: Point(x: -30, y: -20),
      expected: Rect(x: 100, y: 100, width: 170, height: 100),
    ),
    Case(
      edge: .bottomRight,
      travel: Point(x: -30, y: -20),
      expected: Rect(x: 100, y: 100, width: 170, height: 80),
    ),
    Case(
      edge: .bottom,
      travel: Point(x: -30, y: -20),
      expected: Rect(x: 100, y: 100, width: 200, height: 80),
    ),
    Case(
      edge: .bottomLeft,
      travel: Point(x: -30, y: -20),
      expected: Rect(x: 70, y: 100, width: 230, height: 80),
    ),
    Case(
      edge: .left,
      travel: Point(x: -30, y: -20),
      expected: Rect(x: 70, y: 100, width: 230, height: 100),
    ),
  ]

  /// Every handle dragged far inwards, past the opposite side: the box stops at 40.
  static let shrinks = [
    Case(
      edge: .topLeft,
      travel: Point(x: 1000, y: 1000),
      expected: Rect(x: 260, y: 160, width: 40, height: 40),
    ),
    Case(
      edge: .top,
      travel: Point(x: 1000, y: 1000),
      expected: Rect(x: 100, y: 160, width: 200, height: 40),
    ),
    Case(
      edge: .topRight,
      travel: Point(x: -1000, y: 1000),
      expected: Rect(x: 100, y: 160, width: 40, height: 40),
    ),
    Case(
      edge: .right,
      travel: Point(x: -1000, y: 1000),
      expected: Rect(x: 100, y: 100, width: 40, height: 100),
    ),
    Case(
      edge: .bottomRight,
      travel: Point(x: -1000, y: -1000),
      expected: Rect(x: 100, y: 100, width: 40, height: 40),
    ),
    Case(
      edge: .bottom,
      travel: Point(x: -1000, y: -1000),
      expected: Rect(x: 100, y: 100, width: 200, height: 40),
    ),
    Case(
      edge: .bottomLeft,
      travel: Point(x: 1000, y: -1000),
      expected: Rect(x: 260, y: 100, width: 40, height: 40),
    ),
    Case(
      edge: .left,
      travel: Point(x: 1000, y: -1000),
      expected: Rect(x: 260, y: 100, width: 40, height: 100),
    ),
  ]

  /// Every handle dragged far outwards: the box stops at 2000.
  static let grows = [
    Case(
      edge: .topLeft,
      travel: Point(x: -5000, y: -5000),
      expected: Rect(x: -1700, y: -1800, width: 2000, height: 2000),
    ),
    Case(
      edge: .top,
      travel: Point(x: -5000, y: -5000),
      expected: Rect(x: 100, y: -1800, width: 200, height: 2000),
    ),
    Case(
      edge: .topRight,
      travel: Point(x: 5000, y: -5000),
      expected: Rect(x: 100, y: -1800, width: 2000, height: 2000),
    ),
    Case(
      edge: .right,
      travel: Point(x: 5000, y: -5000),
      expected: Rect(x: 100, y: 100, width: 2000, height: 100),
    ),
    Case(
      edge: .bottomRight,
      travel: Point(x: 5000, y: 5000),
      expected: Rect(x: 100, y: 100, width: 2000, height: 2000),
    ),
    Case(
      edge: .bottom,
      travel: Point(x: 5000, y: 5000),
      expected: Rect(x: 100, y: 100, width: 200, height: 2000),
    ),
    Case(
      edge: .bottomLeft,
      travel: Point(x: -5000, y: 5000),
      expected: Rect(x: -1700, y: 100, width: 2000, height: 2000),
    ),
    Case(
      edge: .left,
      travel: Point(x: -5000, y: 5000),
      expected: Rect(x: -1700, y: 100, width: 2000, height: 100),
    ),
  ]

  /// Resizes `a` of the boxed diagram as the case says and checks where the preview puts it.
  private static func check(_ resize: Case) throws {
    let diagram = try ResizeSample.boxed()
    var session = CanvasSession()

    try session.resize("a", from: resize.edge, by: resize.travel, of: diagram)

    #expect(try ResizeSample.shownFrame(of: "a", in: session, of: diagram) == resize.expected)
    #expect(try session.edits(on: diagram).first == ResizeSample.resize(
      "a",
      to: resize.expected.size,
    ))
    #expect(try ResizeSample.shownFrame(of: "b", in: session, of: diagram).origin == Point(
      x: 500,
      y: 130,
    ))
  }

  @Test(arguments: travels)
  func `each handle changes exactly its own sides and leaves the opposite ones where they were`(
    resize: Case,
  ) throws {
    try Self.check(resize)
  }

  @Test(arguments: shrinks)
  func `shrinking past the minimum stops at it, the opposite sides unmoved`(resize: Case) throws {
    try Self.check(resize)
  }

  @Test(arguments: grows)
  func `growing past the maximum stops at it, the opposite sides unmoved`(resize: Case) throws {
    try Self.check(resize)
  }

  @Test
  func `within the slop nothing changes`() throws {
    let diagram = try ResizeSample.boxed()
    var session = CanvasSession()

    try session.resize("a", from: .right, by: Point(x: 2, y: 2), of: diagram)

    #expect(session.isResizing)
    #expect(session.edits(on: diagram).isEmpty)
    #expect(session.shown(diagram) == diagram)
  }

  @Test
  func `past the slop the box takes the whole travel`() throws {
    let diagram = try ResizeSample.boxed()
    var session = CanvasSession()

    try session.resize("a", from: .right, by: Point(x: 4, y: 0), of: diagram)

    #expect(try ResizeSample.shownFrame(of: "a", in: session, of: diagram).size.width == 204)
  }

  @Test
  func `a press and a release on a handle change nothing and keep the selection`() throws {
    let diagram = try ResizeSample.boxed()
    var session = CanvasSession()

    try session.dropResize("a", from: .bottomRight, by: .zero, of: diagram)

    #expect(session.edits(on: diagram).isEmpty)
    #expect(!session.isAwaitingSave)
    #expect(!session.isResizing)
    #expect(try session.selection == [Sample.identifier("a")])
  }
}
