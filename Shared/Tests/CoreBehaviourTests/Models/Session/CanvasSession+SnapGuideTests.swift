import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct CanvasSessionSnapGuideTests {
  /// A step of a drag of `m` in `SnapSample.pair`, and the guides it shows.
  struct Step: CustomTestStringConvertible {
    let travel: Point
    let guides: [SceneGuide]
    let name: String

    var testDescription: String {
      name
    }
  }

  private static func guide(
    _ startX: Double,
    _ startY: Double,
    _ endX: Double,
    _ endY: Double,
  ) -> SceneGuide {
    SceneGuide(start: Point(x: startX, y: startY), end: Point(x: endX, y: endY))
  }

  /// `t` runs from (400, 300) to (560, 430).
  static let steps = [
    Step(travel: Point(x: 390, y: 290), guides: [], name: "neither"),
    Step(
      travel: Point(x: 404, y: 150),
      guides: [guide(400, 150, 400, 430)],
      name: "across, above",
    ),
    Step(
      travel: Point(x: 404, y: 600),
      guides: [guide(400, 300, 400, 640)],
      name: "across, below",
    ),
    Step(
      travel: Point(x: 150, y: 304),
      guides: [guide(150, 300, 560, 300)],
      name: "down, to the left",
    ),
    Step(
      travel: Point(x: 655, y: 347),
      guides: [guide(400, 365, 755, 365)],
      name: "down, to the right, middles",
    ),
    Step(
      travel: Point(x: 404, y: 304),
      guides: [guide(400, 300, 400, 430), guide(400, 300, 560, 300)],
      name: "both",
    ),
  ]

  @Test(arguments: steps)
  func `a guide shows on each snapped axis, along the matched line, across both frames`(
    step: Step,
  ) throws {
    let diagram = try SnapSample.pair()

    let session = try SnapSample.dragged("m", by: [step.travel], of: diagram)

    #expect(session.guides == step.guides)
  }

  @Test
  func `of two pairs that need the same change, edges win over middles`() throws {
    // At 200 across, the middle of `m` is 4 short of the middle of `ta` and its left 4
    // short of the left of `tb`.
    let diagram = try SnapSample.diagram([
      SnapSample.box("m", x: 0, y: 0),
      SnapSample.box("ta", x: 224, y: 300, width: 60),
      SnapSample.box("tb", x: 204, y: 600, width: 120),
    ])

    let session = try SnapSample.dragged("m", by: [Point(x: 200, y: 150)], of: diagram)

    #expect(session.guides == [Self.guide(204, 150, 204, 640)])
  }

  @Test
  func `of two shapes that need the same change, the earlier one wins`() throws {
    let diagram = try SnapSample.diagram([
      SnapSample.box("m", x: 0, y: 0),
      SnapSample.box("t1", x: 204, y: 300),
      SnapSample.box("t2", x: 204, y: 600),
    ])

    let session = try SnapSample.dragged("m", by: [Point(x: 200, y: 150)], of: diagram)

    #expect(session.guides == [Self.guide(204, 150, 204, 340)])
  }

  @Test
  func `a drag of only notes shows no guides`() throws {
    let diagram = try SnapSample.diagram(
      [SnapSample.box("b", x: 300, y: 0)],
      notes: [Sample.note("n", at: Point(x: 0, y: 200))],
    )
    let card = try #require(DragSample.scene(of: diagram).notes.first).frame

    let session = try SnapSample.dragged("n", by: [Point(x: 304 - card.minX, y: 0)], of: diagram)

    #expect(session.shown(diagram) != diagram)
    #expect(session.guides.isEmpty)
  }

  @Test(arguments: [Point.zero, Point(x: 2, y: 0), Point(x: 1, y: -2)])
  func `a press, or a move within the slop, shows no guides`(wander: Point) throws {
    // `t` is 4 out of line across and 2 down with `m`.
    let diagram = try SnapSample.diagram([
      SnapSample.box("m", x: 0, y: 0),
      SnapSample.box("t", x: 4, y: 42),
    ])

    let session = try SnapSample.dragged(
      "m",
      by: wander == .zero ? [] : [wander],
      of: diagram,
    )

    #expect(session.guides.isEmpty)
  }

  @Test
  func `the guides go at the release, and the box stays in line until the drop is settled`(
  ) throws {
    let diagram = try SnapSample.pair()
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.middle(of: "m", in: scene)
    let end = DragSample.point(start, movedBy: 404, 150)
    var session = CanvasSession()
    session.drag(from: start, through: [end], of: diagram)
    try #require(!session.guides.isEmpty)

    session.handle(.released(point: end), on: scene, of: diagram)

    #expect(session.guides.isEmpty)
    #expect(try SnapSample.shownFrame(of: "m", in: session, of: diagram).origin.x == 400)
  }

  @Test
  func `the guides go when an outside change ends the drag`() throws {
    let diagram = try SnapSample.pair()
    var session = try SnapSample.dragged("m", by: [Point(x: 404, y: 150)], of: diagram)
    try #require(!session.guides.isEmpty)

    try session.follow(diagram.applying([.remove(Sample.identifier("m"))]))

    #expect(session.guides.isEmpty)
  }

  @Test
  func `a resize never snaps and shows no guides`() throws {
    let diagram = try SnapSample.pair()
    let scene = DragSample.scene(of: diagram)
    var session = CanvasSession()
    try session.click(at: DragSample.middle(of: "m", in: scene), on: scene, of: diagram)
    let corner = Point(x: 100, y: 40)
    // The right side ends 4 past the left of `t`, the bottom 4 past its top.
    let end = Point(x: 404, y: 304)

    session.handle(
      .pressed(point: corner, slop: CanvasSession.slop, extending: false),
      on: scene,
      of: diagram,
    )
    try #require(session.isResizing)
    session.handle(.moved(to: end), on: scene, of: diagram)

    #expect(session.guides.isEmpty)
    let frame = try SnapSample.shownFrame(of: "m", in: session, of: diagram)
    #expect(frame.maxX == 404)
    #expect(frame.maxY == 304)
  }

  @Test
  func `a selection box shows no guides`() throws {
    let diagram = try SnapSample.pair()
    let scene = DragSample.scene(of: diagram)
    var session = CanvasSession()

    session.handle(
      .pressed(point: Point(x: 200, y: 100), slop: CanvasSession.slop, extending: false),
      on: scene,
      of: diagram,
    )
    session.handle(.moved(to: Point(x: 404, y: 304)), on: scene, of: diagram)

    try #require(session.selectionBox != nil)
    #expect(session.guides.isEmpty)
  }
}
