import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct CanvasSessionSelectionBoxTests {
  /// Where a drag ends, and what its rectangle then selects.
  struct Sweep: CustomTestStringConvertible {
    let from: Point
    let to: Point
    let selects: [String]

    var testDescription: String {
      "from (\(from.x), \(from.y)) to (\(to.x), \(to.y)) selects \(selects)"
    }
  }

  /// A press on empty canvas, clear of everything in the scene.
  private static let empty = Point(x: 200, y: 120)

  /// The stored diagram the plain scene is handed with: it has no shapes, so nothing a press
  /// starts has anything to save.
  private static let diagram = Diagram(title: "Plain", direction: .down)

  /// Boxes `a` and `b` 100 by 40 along the top, 200 apart, joined by `a--b` along y 20
  /// with its label's pill in the middle; a note's card `n` below `a`; and a frame `g` to
  /// the right holding a box `c`, with room inside it that no box covers.
  private static func scene(without removed: String? = nil) throws -> DiagramScene {
    let shapes = try [
      Sample.plainShape("g", form: .frame, frame: Rect(x: 500, y: 0, width: 200, height: 200)),
      Sample.plainShape("a", frame: Rect(x: 0, y: 0, width: 100, height: 40)),
      Sample.plainShape("b", frame: Rect(x: 300, y: 0, width: 100, height: 40)),
      Sample.plainShape("c", frame: Rect(x: 550, y: 80, width: 100, height: 40)),
    ]
    let arrow = try Sample.plainConnector(
      "a--b",
      points: [Point(x: 100, y: 20), Point(x: 300, y: 20)],
      label: Rect(x: 180, y: 10, width: 40, height: 20),
    )
    let note = try Sample.plainNote("n", frame: Rect(x: 0, y: 200, width: 100, height: 60))
    return Sample.plainScene(
      shapes.filter { $0.id.rawValue != removed },
      connectors: [arrow],
      notes: [note].filter { $0.id.rawValue != removed },
    )
  }

  /// A session with the named shapes selected, by a click on the first and Shift-clicks on
  /// the rest.
  private static func session(
    selecting names: [String],
    in scene: DiagramScene,
  ) throws -> CanvasSession {
    var session = CanvasSession()
    for (index, name) in names.enumerated() {
      let frame = try #require(scene.shapes.first { $0.id.rawValue == name }?.frame)
      session.click(at: frame.center, extending: index > 0, on: scene, of: Self.diagram)
    }
    let selected = try Sample.identifiers(names)
    try #require(session.selection == selected)
    return session
  }

  private static func press(
    at point: Point,
    extending: Bool = false,
  ) -> PointerInput {
    .pressed(point: point, slop: CanvasSession.slop, extending: extending)
  }

  /// A press at the start and a move to each point in turn, over the scene.
  private static func sweep(
    _ session: inout CanvasSession,
    from start: Point,
    through points: [Point],
    extending: Bool = false,
    on scene: DiagramScene,
  ) {
    session.handle(press(at: start, extending: extending), on: scene, of: diagram)
    for point in points {
      session.handle(.moved(to: point), on: scene, of: diagram)
    }
  }

  @Test(arguments: [Point(x: 3, y: 0), Point(x: 0, y: -3), Point(x: 2, y: 2), Point(x: 0, y: 0)])
  func `a move within the slop of a press on empty canvas shows no box`(travel: Point) throws {
    let scene = try Self.scene()
    var session = CanvasSession()

    Self.sweep(
      &session,
      from: Self.empty,
      through: [DragSample.point(Self.empty, movedBy: travel.x, travel.y)],
      on: scene,
    )

    #expect(session.selectionBox == nil)
  }

  @Test(arguments: [(60.0, 40.0), (-60, 40), (60, -40), (-60, -40), (3.5, 0)])
  func `past the slop the box runs from the press to the pointer, in every direction`(
    across: Double,
    down: Double,
  ) throws {
    let scene = try Self.scene()
    var session = CanvasSession()
    let end = DragSample.point(Self.empty, movedBy: across, down)

    Self.sweep(&session, from: Self.empty, through: [end], on: scene)

    #expect(
      session.selectionBox == Rect(
        x: min(Self.empty.x, end.x),
        y: min(Self.empty.y, end.y),
        width: abs(across),
        height: abs(down),
      ),
    )
  }

  @Test
  func `the box stays once it has shown, even when the pointer comes back to the press`() throws {
    let scene = try Self.scene()
    var session = CanvasSession()

    Self.sweep(
      &session,
      from: Self.empty,
      through: [DragSample.point(Self.empty, movedBy: 60, 40), Self.empty],
      on: scene,
    )

    #expect(session.selectionBox == Rect(origin: Self.empty, size: Size(width: 0, height: 0)))
  }

  @Test
  func `the release ends the box and keeps what it selected`() throws {
    let scene = try Self.scene()
    var session = CanvasSession()
    let end = Point(x: 90, y: 30)

    Self.sweep(&session, from: Self.empty, through: [end], on: scene)
    try #require(session.selectionBox != nil)
    session.handle(.released(point: end), on: scene, of: Self.diagram)

    #expect(session.selectionBox == nil)
    #expect(try session.selection == Sample.identifiers(["a"]))
  }

  @Test(arguments: [false, true])
  func `a press and release on empty canvas with no move shows no box`(extending: Bool) throws {
    let scene = try Self.scene()
    var session = try Self.session(selecting: ["a", "b"], in: scene)

    session.handle(Self.press(at: Self.empty, extending: extending), on: scene, of: Self.diagram)
    #expect(session.selectionBox == nil)
    session.handle(.released(point: Self.empty), on: scene, of: Self.diagram)

    #expect(session.selectionBox == nil)
    #expect(try session.selection == Sample.identifiers(extending ? ["a", "b"] : []))
  }

  @Test(
    arguments: [
      Sweep(from: Point(x: 200, y: 120), to: Point(x: 90, y: 30), selects: ["a"]),
      Sweep(from: Point(x: 200, y: 120), to: Point(x: 110, y: 45), selects: []),
      Sweep(from: Point(x: 200, y: 120), to: Point(x: 90, y: 210), selects: ["n"]),
      Sweep(from: Point(x: 200, y: 120), to: Point(x: 110, y: 190), selects: []),
      Sweep(from: Point(x: 50, y: 120), to: Point(x: 350, y: 30), selects: ["a", "b"]),
      Sweep(from: Point(x: 200, y: 230), to: Point(x: -20, y: 250), selects: ["n"]),
    ],
  )
  func `a box or a note the rectangle touches, even by a corner, is selected`(
    sweep: Sweep,
  ) throws {
    let scene = try Self.scene()
    var session = CanvasSession()

    Self.sweep(&session, from: sweep.from, through: [sweep.to], on: scene)

    #expect(try session.selection == Sample.identifiers(sweep.selects))
  }

  @Test(
    arguments: [
      Sweep(from: Point(x: 480, y: 250), to: Point(x: 710, y: -10), selects: ["g", "c"]),
      Sweep(from: Point(x: 480, y: 250), to: Point(x: 690, y: -10), selects: ["c"]),
      Sweep(from: Point(x: 480, y: 250), to: Point(x: 710, y: 10), selects: ["c"]),
    ],
  )
  func `a frame is selected only when the rectangle covers it entirely`(sweep: Sweep) throws {
    let scene = try Self.scene()
    var session = CanvasSession()

    Self.sweep(&session, from: sweep.from, through: [sweep.to], on: scene)

    #expect(try session.selection == Sample.identifiers(sweep.selects))
  }

  @Test(
    arguments: [
      Sweep(from: Point(x: 90, y: 120), to: Point(x: 310, y: 5), selects: ["a", "b", "a--b"]),
      Sweep(from: Point(x: 90, y: 120), to: Point(x: 310, y: 15), selects: ["a", "b"]),
      Sweep(from: Point(x: 90, y: 120), to: Point(x: 290, y: 5), selects: ["a"]),
      Sweep(from: Point(x: 200, y: 120), to: Point(x: 90, y: -10), selects: ["a"]),
    ],
  )
  func `an arrow is selected only when the rectangle covers its whole line and its label`(
    sweep: Sweep,
  ) throws {
    let scene = try Self.scene()
    var session = CanvasSession()

    Self.sweep(&session, from: sweep.from, through: [sweep.to], on: scene)

    #expect(try session.selection == Sample.identifiers(sweep.selects))
  }

  @Test
  func `shrinking the rectangle lets go of what it no longer touches`() throws {
    let scene = try Self.scene()
    var session = CanvasSession()

    Self.sweep(&session, from: Self.empty, through: [Point(x: 90, y: 30)], on: scene)
    #expect(try session.selection == Sample.identifiers(["a"]))

    session.handle(.moved(to: Point(x: 110, y: 45)), on: scene, of: Self.diagram)
    #expect(session.selection.isEmpty)
  }

  @Test
  func `with Shift what was selected stays whatever the rectangle does, and its items are added`(
  ) throws {
    let scene = try Self.scene()
    var session = try Self.session(selecting: ["b", "c"], in: scene)

    Self.sweep(
      &session,
      from: Self.empty,
      through: [Point(x: 90, y: 30)],
      extending: true,
      on: scene,
    )
    #expect(try session.selection == Sample.identifiers(["a", "b", "c"]))

    session.handle(.moved(to: Point(x: 350, y: 30)), on: scene, of: Self.diagram)
    #expect(try session.selection == Sample.identifiers(["b", "c"]))

    session.handle(.moved(to: Point(x: 110, y: 45)), on: scene, of: Self.diagram)
    #expect(try session.selection == Sample.identifiers(["b", "c"]))

    session.handle(.released(point: Point(x: 110, y: 45)), on: scene, of: Self.diagram)
    #expect(try session.selection == Sample.identifiers(["b", "c"]))
  }

  @Test
  func `without Shift the earlier selection is gone once the box shows`() throws {
    let scene = try Self.scene()
    var session = try Self.session(selecting: ["b", "c"], in: scene)

    Self.sweep(&session, from: Self.empty, through: [Point(x: 90, y: 30)], on: scene)

    #expect(try session.selection == Sample.identifiers(["a"]))
  }

  @Test
  func `a box drawn on a diagram saves nothing and moves nothing`() throws {
    let diagram = try DragSample.placed()
    let scene = DragSample.scene(of: diagram)
    let start = Point(x: 150, y: 70)
    let end = Point(x: -10, y: -10)
    try #require(scene.item(at: start, reach: 2 * CanvasSession.slop) == nil)
    var session = CanvasSession()

    session.drag(from: start, through: [Point(x: 80, y: 30), end], of: diagram)
    #expect(session.selectionBox != nil)
    #expect(session.edits(on: diagram).isEmpty)
    #expect(session.shown(diagram) == diagram)

    session.handle(.released(point: end), on: scene, of: diagram)
    #expect(session.edits(on: diagram).isEmpty)
    #expect(!session.isAwaitingSave)
    #expect(try session.selection == Sample.identifiers(["a"]))
  }

  @Test(arguments: [false, true])
  func `a box removed by an outside change leaves the selection, and the box goes on`(
    extending: Bool,
  ) throws {
    let scene = try Self.scene()
    let withoutA = try Diagram(
      title: "Without a",
      direction: .down,
      shapes: [Sample.box("b", x: 300), Sample.box("c", x: 550, y: 80)],
      connectors: [],
      notes: [],
    )
    var session = try Self.session(selecting: extending ? ["a", "c"] : [], in: scene)

    Self.sweep(
      &session,
      from: Self.empty,
      through: [Point(x: 90, y: 30)],
      extending: extending,
      on: scene,
    )
    #expect(try session.selection == Sample.identifiers(extending ? ["a", "c"] : ["a"]))
    session.follow(withoutA)
    #expect(try session.selection == Sample.identifiers(extending ? ["c"] : []))

    let after = try Self.scene(without: "a")
    session.handle(.moved(to: Point(x: 80, y: 25)), on: after, of: Self.diagram)
    #expect(try session.selection == Sample.identifiers(extending ? ["c"] : []))
    #expect(session.selectionBox == Rect(x: 80, y: 25, width: 120, height: 95))
  }

  @Test(
    arguments: [
      Point(x: 50, y: 20),
      Point(x: 50, y: 230),
      Point(x: 150, y: 20),
      Point(x: 200, y: 20),
      Point(x: 520, y: 150),
    ],
  )
  func `a press on a box, a note, an arrow or a group's empty inside never starts a box`(
    start: Point,
  ) throws {
    let scene = try Self.scene()
    var session = CanvasSession()

    Self.sweep(
      &session,
      from: start,
      through: [DragSample.point(start, movedBy: -300, -200), Point(x: 900, y: 400)],
      on: scene,
    )

    #expect(session.selectionBox == nil)
  }

  @Test(
    arguments: [
      PointerInput.moved(to: Point(x: 90, y: 30)),
      .released(point: Point(x: 90, y: 30)),
    ],
  )
  func `a move or a release with no press shows no box`(input: PointerInput) throws {
    let scene = try Self.scene()
    var fresh = CanvasSession()
    var afterBox = CanvasSession()
    Self.sweep(&afterBox, from: Self.empty, through: [Point(x: 110, y: 45)], on: scene)
    afterBox.handle(.released(point: Point(x: 110, y: 45)), on: scene, of: Self.diagram)

    fresh.handle(input, on: scene, of: Self.diagram)
    afterBox.handle(input, on: scene, of: Self.diagram)

    #expect(fresh.selectionBox == nil)
    #expect(afterBox.selectionBox == nil)
    #expect(fresh.selection.isEmpty)
    #expect(afterBox.selection.isEmpty)
  }
}
