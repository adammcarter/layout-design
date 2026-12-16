import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct CanvasSessionDraggingTests {
  /// A wander of the pointer from its press, and the slop it was given: 3 points on screen
  /// over the zoom.
  struct Wander: CustomTestStringConvertible {
    let across: Double
    let down: Double
    let slop: Double

    var testDescription: String {
      "\(across) across and \(down) down with a slop of \(slop)"
    }
  }

  /// The edit that moves the named shape by the travel from where it is in the scene.
  private static func move(
    _ name: String,
    in scene: DiagramScene,
    by travel: Point,
    byPerson: Bool = true,
  ) throws -> DiagramEdit {
    let origin = try DragSample.frame(of: name, in: scene).origin
    return try DragSample.move(
      name,
      to: DragSample.point(origin, movedBy: travel.x, travel.y),
      byPerson: byPerson,
    )
  }

  /// The identifiers the edits move, in order.
  private static func moved(by edits: [DiagramEdit]) -> [String] {
    edits.compactMap { edit in
      guard case let .move(identifier, _) = edit else {
        return nil
      }

      return identifier.rawValue
    }
  }

  @Test(
    arguments: [
      Wander(across: 0, down: 0, slop: 3),
      Wander(across: 3, down: 0, slop: 3),
      Wander(across: 2, down: -2, slop: 3),
      Wander(across: -1.4, down: 0, slop: 1.5),
      Wander(across: 0, down: 11.9, slop: 12),
      Wander(across: 8, down: 8, slop: 12),
    ],
  )
  func `a press with no move, or one that stays within the slop, moves nothing`(
    wander: Wander,
  ) throws {
    let diagram = try DragSample.placed()
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.middle(of: "a", in: scene)
    var session = CanvasSession()

    session.drag(
      from: start,
      through: wander.across == 0 && wander.down == 0
        ? []
        : [DragSample.point(start, movedBy: wander.across, wander.down)],
      slop: wander.slop,
      of: diagram,
    )

    #expect(session.edits(on: diagram).isEmpty)
    #expect(session.shown(diagram) == diagram)
  }

  @Test(
    arguments: [
      Wander(across: 3.5, down: 0, slop: 3),
      Wander(across: 40, down: -25, slop: 3),
      Wander(across: 0, down: -1.75, slop: 1.5),
      Wander(across: -9, down: -9, slop: 12),
    ],
  )
  func `past the slop the box sits under the pointer, moved by the whole travel`(
    wander: Wander,
  ) throws {
    // `a` alone: `b` and `c` share its lines, so a small travel would click it into line.
    let diagram = try DragSample.placed().applying([
      .remove(Sample.identifier("b")),
      .remove(Sample.identifier("c")),
    ])
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.middle(of: "a", in: scene)
    var session = CanvasSession()

    session.drag(
      from: start,
      through: [DragSample.point(start, movedBy: wander.across, wander.down)],
      slop: wander.slop,
      of: diagram,
    )

    let travel = Point(x: wander.across, y: wander.down)
    #expect(try session.edits(on: diagram) == [Self.move("a", in: scene, by: travel)])
    let shown = DragSample.scene(of: session.shown(diagram))
    let frame = try DragSample.frame(of: "a", in: shown)
    #expect(frame.origin == Point(x: wander.across, y: wander.down))
  }

  @Test
  func `a drag on a box that is not selected selects it and moves only it`() throws {
    let diagram = try DragSample.placed()
    let scene = DragSample.scene(of: diagram)
    var session = CanvasSession()
    try session.click(at: DragSample.middle(of: "b", in: scene), on: scene, of: diagram)
    let start = try DragSample.middle(of: "a", in: scene)

    session.drag(from: start, through: [DragSample.point(start, movedBy: 30, 10)], of: diagram)

    #expect(try session.selection == Sample.identifiers(["a"]))
    #expect(try session.edits(on: diagram) == [Self.move("a", in: scene, by: Point(x: 30, y: 10))])
  }

  @Test
  func `a drag on a selected box moves the whole selection`() throws {
    let diagram = try DragSample.placed()
    let scene = DragSample.scene(of: diagram)
    var session = CanvasSession()
    try session.click(at: DragSample.middle(of: "a", in: scene), on: scene, of: diagram)
    try session.click(
      at: DragSample.middle(of: "c", in: scene),
      extending: true,
      on: scene,
      of: diagram,
    )
    let start = try DragSample.middle(of: "a", in: scene)

    session.drag(from: start, through: [DragSample.point(start, movedBy: 30, 10)], of: diagram)

    let travel = Point(x: 30, y: 10)
    #expect(try session.selection == Sample.identifiers(["a", "c"]))
    #expect(
      try session.edits(on: diagram) == [
        Self.move("a", in: scene, by: travel),
        Self.move("c", in: scene, by: travel),
      ],
    )
  }

  @Test(arguments: ["holder", "z"])
  func `a selected shape inside a selected frame is moved once, by the travel`(
    pressed: String,
  ) throws {
    let diagram = try DragSample.nested()
    let scene = DragSample.scene(of: diagram)
    var session = CanvasSession()
    try session.click(at: DragSample.middle(of: "z", in: scene), on: scene, of: diagram)
    session.click(
      at: Point(x: 610, y: 190),
      extending: true,
      on: scene,
      of: diagram,
    )
    let selected = try Sample.identifiers(["holder", "z"])
    try #require(session.selection == selected)
    let start = pressed == "z"
      ? try DragSample.middle(of: "z", in: scene)
      : Point(x: 610, y: 190)

    session.drag(from: start, through: [DragSample.point(start, movedBy: 50, 20)], of: diagram)

    let travel = Point(x: 50, y: 20)
    #expect(
      try session.edits(on: diagram) == [
        Self.move("holder", in: scene, by: travel),
        Self.move("z", in: scene, by: travel),
      ],
    )
  }

  @Test
  func `a drag that starts on empty canvas moves nothing`() throws {
    let diagram = try DragSample.placed()
    let scene = DragSample.scene(of: diagram)
    var session = CanvasSession()
    try session.click(at: DragSample.middle(of: "a", in: scene), on: scene, of: diagram)
    let start = Point(x: 150, y: 20)

    session.drag(from: start, through: [DragSample.point(start, movedBy: -120, 60)], of: diagram)
    session.handle(
      .released(point: DragSample.point(start, movedBy: -120, 60)),
      on: scene,
      of: diagram,
    )

    // The drag draws a selection box from (30, 20) to (150, 80), which takes `a`.
    #expect(try session.selection == Sample.identifiers(["a"]))
    #expect(session.edits(on: diagram).isEmpty)
    #expect(!session.isAwaitingSave)
  }

  @Test(arguments: [FlowDirection.down, .right])
  func `from the first step, every shape with no place is held where the arrangement had it`(
    direction: FlowDirection,
  ) throws {
    let diagram = try DragSample.arranged(direction)
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.middle(of: "c", in: scene)
    var session = CanvasSession()

    // Far past everything on both axes, so `c` clicks into line with nothing.
    session.drag(from: start, through: [DragSample.point(start, movedBy: 2500, 2500)], of: diagram)

    let travel = Point(x: 2500, y: 2500)
    let pinned = ["a", "b", "d", "e", "sized"]
    let edits = session.edits(on: diagram)
    #expect(
      Self.moved(by: edits) == ["a", "b", "c", "d", "e", "sized", "note-1", "note-2", "note-3"],
    )
    for name in pinned {
      #expect(try edits.contains(Self.move(name, in: scene, by: .zero, byPerson: false)))
    }
    #expect(try edits.contains(Self.move("c", in: scene, by: travel)))
    let was = Sample.frames(in: scene)
    let now = Sample.frames(in: DragSample.scene(of: session.shown(diagram)))
    for name in pinned + ["inner", "outer"] {
      let before = try #require(was[name])
      let after = try #require(now[name])
      let miss = max(
        abs(after.minX - before.minX),
        abs(after.minY - before.minY),
        abs(after.maxX - before.maxX),
        abs(after.maxY - before.maxY),
      )
      #expect(miss <= 0.5, "\(name) went from \(before) to \(after)")
    }
  }

  @Test
  func `dragging a wrapping frame moves all it holds, at any depth, and saves no move for it`(
  ) throws {
    let diagram = try DragSample.nested()
    let scene = DragSample.scene(of: diagram)
    let outer = try DragSample.frame(of: "outer", in: scene)
    let start = Point(x: outer.minX + 4, y: outer.maxY - 4)
    var session = CanvasSession()

    session.drag(from: start, through: [DragSample.point(start, movedBy: -70, 30)], of: diagram)

    let travel = Point(x: -70, y: 30)
    #expect(
      try session.edits(on: diagram) == [
        Self.move("x", in: scene, by: travel),
        Self.move("y", in: scene, by: travel),
      ],
    )
    let shown = DragSample.scene(of: session.shown(diagram))
    #expect(
      try DragSample.frame(of: "outer", in: shown).origin
        == DragSample.point(outer.origin, movedBy: -70, 30),
    )
  }

  @Test
  func `dragging a sized frame moves it and what it holds`() throws {
    let diagram = try DragSample.nested()
    let scene = DragSample.scene(of: diagram)
    let start = Point(x: 610, y: 190)
    var session = CanvasSession()

    // Far past everything on both axes, so nothing clicks into line.
    session.drag(from: start, through: [DragSample.point(start, movedBy: 1500, 1500)], of: diagram)

    let travel = Point(x: 1500, y: 1500)
    #expect(
      try session.edits(on: diagram) == [
        Self.move("holder", in: scene, by: travel),
        Self.move("z", in: scene, by: travel),
      ],
    )
  }

  @Test(arguments: ["x", "z"])
  func `a dragged shape in a frame moves alone and stays in its frame`(name: String) throws {
    let diagram = try DragSample.nested()
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.middle(of: name, in: scene)
    var session = CanvasSession()

    // Far past everything on both axes, so nothing clicks into line.
    session.drag(from: start, through: [DragSample.point(start, movedBy: 1500, 1500)], of: diagram)

    #expect(
      try session.edits(on: diagram) == [Self.move(name, in: scene, by: Point(x: 1500, y: 1500))],
    )
    let shownDiagram = session.shown(diagram)
    let container = { (diagram: Diagram) in
      diagram.shapes.first { $0.id.rawValue == name }?.container
    }
    #expect(container(shownDiagram) == container(diagram))
    let shown = DragSample.scene(of: shownDiagram)
    let moved = try DragSample.frame(of: name, in: shown)
    let inner = try DragSample.frame(of: "inner", in: shown)
    let holder = try DragSample.frame(of: "holder", in: shown)
    if name == "x" {
      #expect(inner.contains(moved.origin) && inner.contains(Point(x: moved.maxX, y: moved.maxY)))
      #expect(try inner != DragSample.frame(of: "inner", in: scene))
    } else {
      #expect(try holder == DragSample.frame(of: "holder", in: scene))
    }
  }
}

extension CanvasSessionDraggingTests {
  @Test
  func `a press on a box is a drag from the press until its drop is settled`() throws {
    let diagram = try DragSample.placed()
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.middle(of: "a", in: scene)
    var session = CanvasSession()

    session.handle(.pressed(point: start, slop: 3, extending: false), on: scene, of: diagram)
    #expect(session.isDragging)
    session.handle(.moved(to: DragSample.point(start, movedBy: 30, 0)), on: scene, of: diagram)
    #expect(session.isDragging)
    session.handle(
      .released(point: DragSample.point(start, movedBy: 30, 0)),
      on: scene,
      of: diagram,
    )
    #expect(session.isDragging)
    session.settle()

    #expect(!session.isDragging)
  }

  @Test(arguments: [false, true])
  func `a click on a box, or a selection box, is no drag`(isOnEmptyCanvas: Bool) throws {
    let diagram = try DragSample.placed()
    let scene = DragSample.scene(of: diagram)
    let start = try isOnEmptyCanvas
      ? Point(x: 5000, y: 5000)
      : DragSample.middle(of: "a", in: scene)
    var session = CanvasSession()

    session.handle(.pressed(point: start, slop: 3, extending: false), on: scene, of: diagram)
    if isOnEmptyCanvas {
      session.handle(.moved(to: DragSample.point(start, movedBy: 40, 40)), on: scene, of: diagram)
      #expect(!session.isDragging)
    }
    session.handle(.released(point: start), on: scene, of: diagram)

    #expect(!session.isDragging)
  }
}
