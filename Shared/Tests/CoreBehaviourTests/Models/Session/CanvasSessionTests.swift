import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct CanvasSessionTests {
  /// Where a press lands.
  enum Spot: CaseIterable {
    /// The canvas between the two boxes.
    case between
    /// Far past everything drawn.
    case pastTheDrawing
  }

  /// A release some way from its press: right and down of it.
  struct Wobble: CustomTestStringConvertible {
    let across: Double
    let down: Double
    let isClick: Bool

    var testDescription: String {
      "released \(across) across and \(down) down"
    }
  }

  /// The stored diagram the plain scene is handed with: it has no shapes, so nothing a press
  /// starts has anything to save.
  private static let diagram = Diagram(title: "Plain", direction: .down)

  private static let middleOfA = Point(x: 50, y: 20)
  private static let middleOfB = Point(x: 250, y: 20)
  private static let middles = [
    "a": middleOfA,
    "b": middleOfB,
    "c": Point(x: 20, y: 120),
    "n": Point(x: 75, y: 120),
  ]

  /// Boxes `a` and `b` side by side, 100 apart, and a note's card over the right half of
  /// a third box `c` below them.
  private static func scene() throws -> DiagramScene {
    try Sample.plainScene(
      [
        Sample.plainShape("a", frame: Rect(x: 0, y: 0, width: 100, height: 40)),
        Sample.plainShape("b", frame: Rect(x: 200, y: 0, width: 100, height: 40)),
        Sample.plainShape("c", frame: Rect(x: 0, y: 100, width: 100, height: 40)),
      ],
      notes: [Sample.plainNote("n", frame: Rect(x: 50, y: 90, width: 80, height: 60))],
    )
  }

  private static func point(of spot: Spot) -> Point {
    switch spot {
    case .between:
      Point(x: 150, y: 20)
    case .pastTheDrawing:
      Point(x: -500, y: 900)
    }
  }

  /// A session with the named shapes selected, by a click and then Shift-clicks.
  private static func session(
    selecting names: [String],
    in scene: DiagramScene,
  ) throws -> CanvasSession {
    var session = CanvasSession()
    for (index, name) in names.enumerated() {
      let middle = try #require(middles[name])
      session.click(at: middle, extending: index > 0, on: scene, of: Self.diagram)
    }
    return session
  }

  private static func press(
    at point: Point,
    extending: Bool = false,
  ) -> PointerInput {
    .pressed(point: point, slop: CanvasSession.slop, extending: extending)
  }

  @Test
  func `a new session selects nothing`() {
    #expect(CanvasSession().selection.isEmpty)
  }

  @Test(
    arguments: [
      ([], "a"),
      (["b"], "a"),
      (["a"], "b"),
      (["a", "c"], "b"),
    ],
  )
  func `a press on a box that is not selected selects only it, at the press`(
    selected: [String],
    target: String,
  ) throws {
    let scene = try Self.scene()
    var session = try Self.session(selecting: selected, in: scene)

    try session.handle(Self.press(at: #require(Self.middles[target])), on: scene, of: Self.diagram)

    #expect(try session.selection == Sample.identifiers([target]))
  }

  @Test
  func `a press on a selected box changes nothing until it is released, then only it is selected`(
  ) throws {
    let scene = try Self.scene()
    var session = try Self.session(selecting: ["a", "b"], in: scene)

    session.handle(Self.press(at: Self.middleOfA), on: scene, of: Self.diagram)
    #expect(try session.selection == Sample.identifiers(["a", "b"]))

    session.handle(.released(point: Self.middleOfA), on: scene, of: Self.diagram)
    #expect(try session.selection == Sample.identifiers(["a"]))
  }

  @Test(
    arguments: [
      Wobble(across: 3, down: 0, isClick: true),
      Wobble(across: 0, down: -3, isClick: true),
      Wobble(across: 2, down: 2, isClick: true),
      Wobble(across: 3.5, down: 0, isClick: false),
      Wobble(across: 0, down: 40, isClick: false),
      Wobble(across: 3, down: 3, isClick: false),
    ],
  )
  func `a release within the slop is a click, and one past it changes nothing`(
    wobble: Wobble,
  ) throws {
    let scene = try Self.scene()
    var session = try Self.session(selecting: ["a", "b"], in: scene)
    let end = Point(x: Self.middleOfA.x + wobble.across, y: Self.middleOfA.y + wobble.down)

    session.handle(Self.press(at: Self.middleOfA), on: scene, of: Self.diagram)
    session.handle(.released(point: end), on: scene, of: Self.diagram)

    #expect(try session.selection == Sample.identifiers(wobble.isClick ? ["a"] : ["a", "b"]))
  }

  @Test(
    arguments: [
      (["a"], ["a", "b"]),
      (["a", "b"], ["a"]),
      (["b"], []),
      ([], ["b"]),
    ],
  )
  func `a press with Shift on a box adds it when it is not selected and takes it away when it is`(
    selected: [String],
    expected: [String],
  ) throws {
    let scene = try Self.scene()
    var session = try Self.session(selecting: selected, in: scene)

    session.handle(Self.press(at: Self.middleOfB, extending: true), on: scene, of: Self.diagram)
    #expect(try session.selection == Sample.identifiers(expected))

    session.handle(.released(point: Self.middleOfB), on: scene, of: Self.diagram)
    #expect(try session.selection == Sample.identifiers(expected))
  }

  @Test(arguments: Spot.allCases)
  func `a press on empty canvas or past the drawing clears the selection`(spot: Spot) throws {
    let scene = try Self.scene()
    var session = try Self.session(selecting: ["a", "b"], in: scene)

    session.handle(Self.press(at: Self.point(of: spot)), on: scene, of: Self.diagram)

    #expect(session.selection.isEmpty)
  }

  @Test(arguments: Spot.allCases)
  func `a press with Shift on empty canvas or past the drawing changes nothing`(
    spot: Spot,
  ) throws {
    let scene = try Self.scene()
    var session = try Self.session(selecting: ["a", "b"], in: scene)

    session.click(at: Self.point(of: spot), extending: true, on: scene, of: Self.diagram)

    #expect(try session.selection == Sample.identifiers(["a", "b"]))
  }

  @Test(arguments: [[], ["a", "c"], ["c"]])
  func `a press on a note's card selects only the note, not the box under it`(
    selected: [String],
  ) throws {
    let scene = try Self.scene()
    var session = try Self.session(selecting: selected, in: scene)

    session.handle(Self.press(at: Point(x: 75, y: 120)), on: scene, of: Self.diagram)

    #expect(try session.selection == Sample.identifiers(["n"]))
  }

  @Test(
    arguments: [
      (["a"], "n", ["a", "n"]),
      (["a", "n"], "n", ["a"]),
      (["n"], "b", ["b", "n"]),
      (["n", "b"], "b", ["n"]),
      (["n"], "n", []),
    ],
  )
  func `a press with Shift adds a note or takes it away, with boxes and notes mixed`(
    selected: [String],
    pressed: String,
    expected: [String],
  ) throws {
    let scene = try Self.scene()
    var session = try Self.session(selecting: selected, in: scene)

    try session.click(
      at: #require(Self.middles[pressed]),
      extending: true,
      on: scene,
      of: Self.diagram,
    )

    #expect(try session.selection == Sample.identifiers(expected))
  }

  @Test
  func `a note that leaves the diagram leaves the selection, and the box stays`() throws {
    let withNote = try Diagram(
      title: "With a note",
      direction: .down,
      shapes: [Sample.box("a", x: 0)],
      connectors: [],
      notes: [Sample.note("n", pinnedTo: "a")],
    )
    let withoutNote = try withNote.applying([.remove(Sample.identifier("n"))])
    let scene = try Self.scene()
    var session = try Self.session(selecting: ["a", "n"], in: scene)

    session.follow(withNote)
    #expect(try session.selection == Sample.identifiers(["a", "n"]))

    session.follow(withoutNote)
    #expect(try session.selection == Sample.identifiers(["a"]))
  }

  @Test(
    arguments: [
      PointerInput.released(point: Point(x: 50, y: 20)),
      .moved(to: Point(x: 50, y: 20)),
      .moved(to: Point(x: 150, y: 20)),
    ],
  )
  func `a move or a release with no press changes nothing`(input: PointerInput) throws {
    let scene = try Self.scene()
    var session = try Self.session(selecting: ["a", "b"], in: scene)
    // A drag from a selected box that ends far off: the press it made is over.
    session.handle(Self.press(at: Self.middleOfA), on: scene, of: Self.diagram)
    session.handle(.released(point: Point(x: 50, y: 400)), on: scene, of: Self.diagram)
    let before = session

    session.handle(input, on: scene, of: Self.diagram)

    #expect(session == before)
  }

  @Test
  func `a shape that leaves the diagram leaves the selection, and the others stay`() throws {
    let both = try Diagram(
      title: "Both",
      direction: .down,
      shapes: [Sample.box("a", x: 0), Sample.box("b", x: 200)],
      connectors: [],
      notes: [],
    )
    let onlyB = try Diagram(
      title: "Only b",
      direction: .down,
      shapes: [Sample.box("b", x: 200)],
      connectors: [],
      notes: [],
    )
    let scene = try Self.scene()
    var session = try Self.session(selecting: ["a", "b"], in: scene)

    session.follow(both)
    #expect(try session.selection == Sample.identifiers(["a", "b"]))

    session.follow(onlyB)
    #expect(try session.selection == Sample.identifiers(["b"]))
  }

  @Test
  func `a click on a selected shape that leaves the diagram before the release selects nothing new`(
  ) throws {
    let onlyB = try Diagram(
      title: "Only b",
      direction: .down,
      shapes: [Sample.box("b", x: 200)],
      connectors: [],
      notes: [],
    )
    let scene = try Self.scene()
    var session = try Self.session(selecting: ["a", "b"], in: scene)

    session.handle(Self.press(at: Self.middleOfA), on: scene, of: Self.diagram)
    session.follow(onlyB)
    session.handle(.released(point: Self.middleOfA), on: scene, of: Self.diagram)

    #expect(try session.selection == Sample.identifiers(["b"]))
  }
}
