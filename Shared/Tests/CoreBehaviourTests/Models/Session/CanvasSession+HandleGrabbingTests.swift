import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct CanvasSessionHandleGrabbingTests {
  @Test(arguments: [0.75, 3, 30])
  func `a press within reach of a handle grabs it, the reach a distance on screen`(
    slop: Double,
  ) throws {
    let diagram = try ResizeSample.roomy()
    let scene = DragSample.scene(of: diagram)
    let frame = try DragSample.frame(of: "a", in: scene)
    let handle = ResizeSample.point(of: .bottom, on: frame)
    let reach = 2 * slop

    for offset in [
      Point(x: 0, y: 0.9 * reach),
      Point(x: 0, y: -0.9 * reach),
      Point(x: 0.6 * reach, y: 0.6 * reach),
    ] {
      var session = CanvasSession()
      session.click(at: frame.center, on: scene, of: diagram)
      let press = DragSample.point(handle, movedBy: offset.x, offset.y)

      session.handle(.pressed(point: press, slop: slop, extending: false), on: scene, of: diagram)

      #expect(session.isResizing, "pressed \(offset) from the handle")
    }
  }

  @Test(arguments: [0.75, 3, 30])
  func `just out of reach, a press is whatever lies there`(slop: Double) throws {
    let diagram = try ResizeSample.roomy()
    let scene = DragSample.scene(of: diagram)
    let frame = try DragSample.frame(of: "a", in: scene)
    let handle = ResizeSample.point(of: .bottom, on: frame)
    let reach = 2 * slop

    for (offset, expected) in [(1.1 * reach, [String]()), (-1.1 * reach, ["a"])] {
      var session = CanvasSession()
      session.click(at: frame.center, on: scene, of: diagram)
      let press = DragSample.point(handle, movedBy: 0, offset)

      session.handle(.pressed(point: press, slop: slop, extending: false), on: scene, of: diagram)

      #expect(!session.isResizing, "pressed \(offset) from the handle")
      #expect(session.isDragging == !expected.isEmpty)
      #expect(try session.selection == Sample.identifiers(expected))
    }
  }

  @Test
  func `a handle is grabbed before a note's card over it`() throws {
    let diagram = try ResizeSample.boxed(notes: [Sample.note(
      "note-1",
      pinnedTo: "a",
      at: Point(x: 80, y: 80),
    )])
    let scene = DragSample.scene(of: diagram)
    let handle = ResizeSample.point(of: .topLeft, on: ResizeSample.frame)
    let card = try Sample.identifier("note-1")
    try #require(scene.item(at: handle) == card)
    var session = CanvasSession()
    session.click(at: ResizeSample.frame.center, on: scene, of: diagram)

    session.handle(
      .pressed(point: handle, slop: CanvasSession.slop, extending: false),
      on: scene,
      of: diagram,
    )

    #expect(session.isResizing)
    #expect(try session.selection == [Sample.identifier("a")])
  }

  @Test
  func `a handle is grabbed before an arrow under it`() throws {
    let diagram = try ResizeSample.boxed()
    let scene = DragSample.scene(of: diagram)
    let press = DragSample.point(
      ResizeSample.point(of: .right, on: ResizeSample.frame),
      movedBy: 4,
      0,
    )
    let arrow = try Sample.identifier("a--b")
    try #require(scene.item(at: press, reach: 2 * CanvasSession.slop) == arrow)
    var session = CanvasSession()
    session.click(at: ResizeSample.frame.center, on: scene, of: diagram)

    session.handle(
      .pressed(point: press, slop: CanvasSession.slop, extending: false),
      on: scene,
      of: diagram,
    )

    #expect(session.isResizing)
    #expect(try session.selection == [Sample.identifier("a")])
  }

  @Test(arguments: [false, true])
  func `a resize changes no selection, and starts no drag or selection box`(
    extending: Bool,
  ) throws {
    let diagram = try ResizeSample.boxed()
    let scene = DragSample.scene(of: diagram)
    var session = CanvasSession()
    session.click(at: ResizeSample.frame.center, on: scene, of: diagram)
    let handle = ResizeSample.point(of: .bottomRight, on: ResizeSample.frame)

    session.handle(
      .pressed(point: handle, slop: CanvasSession.slop, extending: extending),
      on: scene,
      of: diagram,
    )
    session.handle(.moved(to: DragSample.point(handle, movedBy: 300, 200)), on: scene, of: diagram)

    #expect(try session.selection == [Sample.identifier("a")])
    #expect(session.selectionBox == nil)
    #expect(try ResizeSample.shownFrame(of: "a", in: session, of: diagram).origin == ResizeSample
      .frame.origin)
    #expect(try ResizeSample.shownFrame(of: "b", in: session, of: diagram).origin == Point(
      x: 500,
      y: 130,
    ))
  }

  /// A box `a` 120 by 44, its size from its words, placed at the origin, and `b` far off.
  private static func small() throws -> Diagram {
    try Diagram(
      title: "Small",
      direction: .down,
      shapes: [Sample.shape("a", at: Point(x: 0, y: 0)), Sample.box("b", x: 600)],
      connectors: [],
      notes: [],
    )
  }

  @Test
  func `at 10% a press at the middle of a small selected box presses the box, and a drag moves it`(
  ) throws {
    let diagram = try Self.small()
    let scene = DragSample.scene(of: diagram)
    let frame = try DragSample.frame(of: "a", in: scene)
    try #require(frame.size == Size(width: 120, height: 44))
    var session = CanvasSession()
    session.click(at: frame.center, on: scene, of: diagram)

    session.drag(
      from: frame.center,
      through: [DragSample.point(frame.center, movedBy: 50, 0)],
      slop: 30,
      of: diagram,
    )

    #expect(!session.isResizing)
    #expect(session.isDragging)
    #expect(try ResizeSample.shownFrame(of: "a", in: session, of: diagram) == Rect(
      x: 50,
      y: 0,
      width: 120,
      height: 44,
    ))
  }

  @Test(arguments: HandleEdge.allCases)
  func `at 10% a press on a handle's own point of a small box still grabs it`(
    edge: HandleEdge,
  ) throws {
    let diagram = try Self.small()
    let scene = DragSample.scene(of: diagram)
    let frame = try DragSample.frame(of: "a", in: scene)
    var session = CanvasSession()
    session.click(at: frame.center, on: scene, of: diagram)

    session.handle(
      .pressed(point: ResizeSample.point(of: edge, on: frame), slop: 30, extending: false),
      on: scene,
      of: diagram,
    )

    #expect(session.isResizing)
  }

  @Test(arguments: [(30.0, 10.9, true), (30, 11.1, false), (3, 5.9, true), (3, 6.1, false)])
  func `the reach is twice the slop, but never more than a quarter of the box's shorter side`(
    slop: Double,
    distance: Double,
    grabs: Bool,
  ) throws {
    let diagram = try Self.small()
    let scene = DragSample.scene(of: diagram)
    let frame = try DragSample.frame(of: "a", in: scene)
    var session = CanvasSession()
    session.click(at: frame.center, on: scene, of: diagram)
    let press = DragSample.point(ResizeSample.point(of: .bottom, on: frame), movedBy: 0, distance)

    session.handle(.pressed(point: press, slop: slop, extending: false), on: scene, of: diagram)

    #expect(session.isResizing == grabs)
  }
}
