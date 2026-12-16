import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct CanvasSessionArrowTests {
  /// Boxes `a` and `b` a person placed side by side, 100 by 40 and 300 apart, joined by
  /// `a--b`, a line with no label along y 20 from x 100 to x 400.
  private static func pair() throws -> Diagram {
    try Diagram(
      title: "Pair",
      direction: .down,
      shapes: [Sample.box("a", x: 0), Sample.box("b", x: 400)],
      connectors: [Sample.connector("a--b", from: "a", to: "b")],
      notes: [],
    )
  }

  /// Where a press on the named item lands in the scene: the middle of a box, of a note's
  /// card, or a point on an arrow's line clear of everything else.
  private static func spot(
    of name: String,
    in scene: DiagramScene,
  ) throws -> Point {
    if scene.connectors.contains(where: { $0.id.rawValue == name }) {
      return try ArrowProbe.onLine(of: name, in: scene)
    }
    if scene.notes.contains(where: { $0.id.rawValue == name }) {
      return try DragSample.card(of: name, in: scene).center
    }
    return try DragSample.middle(of: name, in: scene)
  }

  /// A session with the named items selected, by a click on the first and Shift-clicks on
  /// the rest.
  private static func session(
    selecting names: [String],
    of diagram: Diagram,
  ) throws -> CanvasSession {
    let scene = DragSample.scene(of: diagram)
    var session = CanvasSession()
    for (index, name) in names.enumerated() {
      try session.click(at: spot(of: name, in: scene), extending: index > 0, on: scene, of: diagram)
    }
    let selected = try Sample.identifiers(names)
    try #require(session.selection == selected)
    return session
  }

  @Test(arguments: [0.25, 4], [5.0, -5])
  func `a press 5 screen points from a line selects it at any zoom`(
    zoom: Double,
    screenPoints: Double,
  ) throws {
    let diagram = try Self.pair()
    let scene = DragSample.scene(of: diagram)
    let point = Point(x: 250, y: 20 + screenPoints / zoom)
    try #require(ArrowProbe.isClear(point, in: scene))
    var session = CanvasSession()

    session.handle(
      .pressed(point: point, slop: 3 / zoom, extending: false),
      on: scene,
      of: diagram,
    )

    #expect(try session.selection == Sample.identifiers(["a--b"]))
  }

  @Test(arguments: [0.25, 4], [8.0, -8])
  func `a press 8 screen points from a line is empty canvas at any zoom`(
    zoom: Double,
    screenPoints: Double,
  ) throws {
    let diagram = try Self.pair()
    let scene = DragSample.scene(of: diagram)
    let point = Point(x: 250, y: 20 + screenPoints / zoom)
    try #require(ArrowProbe.isClear(point, in: scene))
    var session = try Self.session(selecting: ["a"], of: diagram)

    session.handle(
      .pressed(point: point, slop: 3 / zoom, extending: false),
      on: scene,
      of: diagram,
    )

    #expect(session.selection.isEmpty)
  }

  @Test(arguments: [[], ["a"], ["a", "note-1"], ["b", "a--b"]])
  func `a press on an arrow selects only it`(selected: [String]) throws {
    let diagram = try DragSample.noted()
    let scene = DragSample.scene(of: diagram)
    var session = try Self.session(selecting: selected, of: diagram)
    let point = try Self.spot(of: "a--b", in: scene)

    session.handle(
      .pressed(point: point, slop: CanvasSession.slop, extending: false),
      on: scene,
      of: diagram,
    )
    session.handle(.released(point: point), on: scene, of: diagram)

    #expect(try session.selection == Sample.identifiers(["a--b"]))
  }

  @Test
  func `a press on a selected arrow changes nothing until it is released, then only it is selected`(
  ) throws {
    let diagram = try DragSample.noted()
    let scene = DragSample.scene(of: diagram)
    var session = try Self.session(selecting: ["a", "a--b"], of: diagram)
    let point = try Self.spot(of: "a--b", in: scene)

    session.handle(
      .pressed(point: point, slop: CanvasSession.slop, extending: false),
      on: scene,
      of: diagram,
    )
    #expect(try session.selection == Sample.identifiers(["a", "a--b"]))

    session.handle(.released(point: point), on: scene, of: diagram)
    #expect(try session.selection == Sample.identifiers(["a--b"]))
  }

  @Test(
    arguments: [
      (["a"], "a--b", ["a", "a--b"]),
      (["a", "a--b"], "a--b", ["a"]),
      (["a--b"], "note-1", ["a--b", "note-1"]),
      (["a--b", "note-1"], "b", ["a--b", "note-1", "b"]),
      (["note-1", "a--b"], "a--b", ["note-1"]),
      (["a--b"], "a--b", []),
    ],
  )
  func `a press with Shift adds an arrow or takes it away, mixed with boxes and notes`(
    selected: [String],
    pressed: String,
    expected: [String],
  ) throws {
    let diagram = try DragSample.noted()
    let scene = DragSample.scene(of: diagram)
    var session = try Self.session(selecting: selected, of: diagram)

    try session.click(
      at: Self.spot(of: pressed, in: scene),
      extending: true,
      on: scene,
      of: diagram,
    )

    #expect(try session.selection == Sample.identifiers(expected))
  }

  @Test
  func `an arrow stays selected while it is in the diagram and leaves when it is removed`(
  ) throws {
    let diagram = try Self.pair()
    let without = try diagram.applying([.remove(Sample.identifier("a--b"))])
    var session = try Self.session(selecting: ["a", "a--b"], of: diagram)

    session.follow(diagram)
    #expect(try session.selection == Sample.identifiers(["a", "a--b"]))

    session.follow(without)
    #expect(try session.selection == Sample.identifiers(["a"]))
  }

  @Test(arguments: [[], ["a", "a--b"], ["a--b", "note-1"]])
  func `a drag that starts on an arrow moves nothing, saves nothing and leaves it selected`(
    selected: [String],
  ) throws {
    let diagram = try DragSample.noted()
    let scene = DragSample.scene(of: diagram)
    var session = try Self.session(selecting: selected, of: diagram)
    let start = try Self.spot(of: "a--b", in: scene)
    let end = DragSample.point(start, movedBy: 60, 40)
    let expected = selected.isEmpty ? ["a--b"] : selected

    session.drag(from: start, through: [DragSample.point(start, movedBy: 20, 10), end], of: diagram)
    #expect(session.edits(on: diagram).isEmpty)
    #expect(session.shown(diagram) == diagram)

    session.handle(.released(point: end), on: scene, of: diagram)
    #expect(session.edits(on: diagram).isEmpty)
    #expect(!session.isAwaitingSave)
    #expect(try session.selection == Sample.identifiers(expected))
  }

  @Test
  func `dragging a box with an arrow selected moves only the box, and the arrow follows it`(
  ) throws {
    let diagram = try DragSample.noted()
    let scene = DragSample.scene(of: diagram)
    var session = try Self.session(selecting: ["a", "a--b"], of: diagram)
    let start = try DragSample.middle(of: "a", in: scene)
    let travel = Point(x: 30, y: 160)
    let end = DragSample.point(start, movedBy: travel.x, travel.y)
    let origin = try DragSample.frame(of: "a", in: scene).origin

    session.drag(from: start, through: [end], of: diagram)
    let during = session.edits(on: diagram)
    let shown = DragSample.scene(of: session.shown(diagram))
    session.handle(.released(point: end), on: scene, of: diagram)

    let moveA = try DragSample.move("a", to: DragSample.point(origin, movedBy: travel.x, travel.y))
    #expect(DragSample.byPerson(during) == [moveA])
    #expect(DragSample.places(of: "a--b", in: during).isEmpty)
    #expect(DragSample.byPerson(session.edits(on: diagram)) == [moveA])
    #expect(session.isAwaitingSave)
    #expect(
      try ArrowProbe.connector("a--b", in: shown).points
        != ArrowProbe.connector("a--b", in: scene).points,
    )

    let stored = try diagram.applying(session.edits(on: diagram))
    session.follow(stored)
    session.settle()
    #expect(try session.selection == Sample.identifiers(["a", "a--b"]))
  }
}
