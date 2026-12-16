import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct CanvasSessionLinkGrabbingTests {
  /// The centre of the dot of `a` in `LinkSample.roomy()`, worked out by hand: 6 slops out
  /// from the middle of its right side, at (700, 300).
  private static func centre(slop: Double) -> Point {
    Point(x: 700 + 6 * slop, y: 300)
  }

  /// A session making arrows from the template, with `a` of the roomy diagram selected.
  private static func selected(
    on scene: DiagramScene,
    of diagram: Diagram,
  ) throws -> CanvasSession {
    var session = try LinkSample.session()
    try session.click(at: DragSample.middle(of: "a", in: scene), on: scene, of: diagram)
    return session
  }

  @Test(arguments: [0.75, 3, 30])
  func `a press on the dot's centre or within reach of it starts a link, at any zoom's slop`(
    slop: Double,
  ) throws {
    let diagram = try LinkSample.roomy()
    let scene = DragSample.scene(of: diagram)
    let reach = 2 * slop

    for offset in [
      Point.zero,
      Point(x: 0.9 * reach, y: 0),
      Point(x: -0.9 * reach, y: 0),
      Point(x: 0, y: 0.9 * reach),
      Point(x: 0, y: -0.9 * reach),
      Point(x: 0.6 * reach, y: 0.6 * reach),
    ] {
      var session = try Self.selected(on: scene, of: diagram)
      let press = DragSample.point(Self.centre(slop: slop), movedBy: offset.x, offset.y)

      session.handle(.pressed(point: press, slop: slop, extending: false), on: scene, of: diagram)

      #expect(session.isLinking, "pressed \(offset) from the dot's centre")
      #expect(try session.selection == [Sample.identifier("a")])
      #expect(!session.isDragging)
      #expect(!session.isResizing)
    }
  }

  @Test(arguments: [0.75, 3, 30])
  func `just out of reach of the dot, a press is whatever lies there`(slop: Double) throws {
    let diagram = try LinkSample.roomy()
    let scene = DragSample.scene(of: diagram)
    let reach = 2 * slop

    for offset in [Point(x: 1.1 * reach, y: 0), Point(x: 0, y: 1.1 * reach)] {
      var session = try Self.selected(on: scene, of: diagram)
      let press = DragSample.point(Self.centre(slop: slop), movedBy: offset.x, offset.y)
      try #require(scene.item(at: press, reach: reach) == nil)

      session.handle(.pressed(point: press, slop: slop, extending: false), on: scene, of: diagram)

      #expect(!session.isLinking, "pressed \(offset) from the dot's centre")
      #expect(session.selection.isEmpty)
    }
  }

  @Test(arguments: [0.75, 3, 30])
  func `a handle's own point still resizes, the dot's own point links, the middle still drags`(
    slop: Double,
  ) throws {
    let diagram = try LinkSample.roomy()
    let scene = DragSample.scene(of: diagram)
    let frame = try DragSample.frame(of: "a", in: scene)
    let presses = try [
      ResizeSample.point(of: .right, on: frame),
      LinkSample.dotCentre(in: scene.selecting([Sample.identifier("a")]), slop: slop),
      frame.center,
    ]
    var resizing: [Bool] = []
    var linking: [Bool] = []
    var dragging: [Bool] = []

    for press in presses {
      var session = try Self.selected(on: scene, of: diagram)
      session.handle(.pressed(point: press, slop: slop, extending: false), on: scene, of: diagram)
      resizing.append(session.isResizing)
      linking.append(session.isLinking)
      dragging.append(session.isDragging && !session.isResizing)
    }

    #expect(resizing == [true, false, false])
    #expect(linking == [false, true, false])
    #expect(dragging == [false, false, true])
    #expect(presses[1] == Self.centre(slop: slop))
  }

  @Test
  func `the dot is grabbed before a note's card over it`() throws {
    let diagram = try LinkSample.boxes(notes: [
      Sample.note("note-1", pinnedTo: "a", at: Point(x: 310, y: 140)),
    ])
    let scene = DragSample.scene(of: diagram)
    let centre = Point(x: 318, y: 150)
    let note = try Sample.identifier("note-1")
    try #require(scene.item(at: centre) == note)
    var session = try LinkSample.session()
    session.click(at: ResizeSample.frame.center, on: scene, of: diagram)

    session.handle(
      .pressed(point: centre, slop: CanvasSession.slop, extending: false),
      on: scene,
      of: diagram,
    )

    #expect(session.isLinking)
    #expect(try session.selection == [Sample.identifier("a")])
  }

  @Test
  func `with two boxes selected there is no dot to press`() throws {
    let diagram = try LinkSample.boxes()
    let scene = DragSample.scene(of: diagram)
    var session = try LinkSample.session()
    session.click(at: ResizeSample.frame.center, on: scene, of: diagram)
    try session.click(
      at: DragSample.middle(of: "b", in: scene),
      extending: true,
      on: scene,
      of: diagram,
    )

    session.handle(
      .pressed(point: Point(x: 318, y: 150), slop: CanvasSession.slop, extending: false),
      on: scene,
      of: diagram,
    )

    #expect(!session.isLinking)
    #expect(session.selection.isEmpty)
  }
}
