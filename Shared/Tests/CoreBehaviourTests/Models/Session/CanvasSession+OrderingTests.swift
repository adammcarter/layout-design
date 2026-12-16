import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Bring to Front and Send to Back: the selected shapes, connectors and notes move to the end or
/// the start of their own list, keeping their own order, a group taking what it holds along;
/// the scene draws them in that order, and every box stays in front of its own group.
struct CanvasSessionOrderingTests {
  /// One reorder of the stack and the orders it leaves.
  struct Case: Sendable, CustomTestStringConvertible {
    let move: OrderMove
    let selected: [String]
    let shapes: [String]
    let drawn: [String]
    let connectors: [String]
    let notes: [String]

    var testDescription: String {
      "\(move == .front ? "to the front" : "to the back"): \(selected.joined(separator: ", "))"
    }
  }

  static let stackShapes = ["g", "a", "b", "c", "d"]
  static let stackConnectors = ["x", "y", "z"]
  static let stackNotes = ["n1", "n2", "n3"]

  static let cases = [
    Case(
      move: .front,
      selected: ["c", "a"],
      shapes: ["g", "b", "d", "a", "c"],
      drawn: ["g", "b", "d", "a", "c"],
      connectors: stackConnectors,
      notes: stackNotes,
    ),
    Case(
      move: .front,
      selected: ["g"],
      shapes: ["c", "d", "g", "a", "b"],
      drawn: ["g", "c", "d", "a", "b"],
      connectors: stackConnectors,
      notes: stackNotes,
    ),
    Case(
      move: .back,
      selected: ["d"],
      shapes: ["d", "g", "a", "b", "c"],
      drawn: ["g", "d", "a", "b", "c"],
      connectors: stackConnectors,
      notes: stackNotes,
    ),
    Case(
      move: .back,
      selected: ["c", "b"],
      shapes: ["b", "c", "g", "a", "d"],
      drawn: ["g", "b", "c", "a", "d"],
      connectors: stackConnectors,
      notes: stackNotes,
    ),
    Case(
      move: .front,
      selected: ["x"],
      shapes: stackShapes,
      drawn: stackShapes,
      connectors: ["y", "z", "x"],
      notes: stackNotes,
    ),
    Case(
      move: .back,
      selected: ["z", "n3"],
      shapes: stackShapes,
      drawn: stackShapes,
      connectors: ["z", "x", "y"],
      notes: ["n3", "n1", "n2"],
    ),
    Case(
      move: .front,
      selected: ["n1", "a"],
      shapes: ["g", "b", "c", "d", "a"],
      drawn: ["g", "b", "c", "d", "a"],
      connectors: stackConnectors,
      notes: ["n2", "n3", "n1"],
    ),
  ]

  /// A group `g` holding `a` and `b`, then `c` and `d`, overlapping down a diagonal, all
  /// placed by a person; arrows `x` (c to d), `y` (a to b) and `z` (a to c); and three free
  /// notes `n1` to `n3` on top of each other.
  static func stack() throws -> Diagram {
    try Diagram(
      title: "Stack",
      direction: .down,
      shapes: [
        Sample.shape("g", form: .frame),
        ArrangeSample.box("a", x: 0, y: 0, container: "g"),
        ArrangeSample.box("b", x: 20, y: 20, container: "g"),
        ArrangeSample.box("c", x: 40, y: 40),
        ArrangeSample.box("d", x: 60, y: 60),
      ],
      connectors: [
        Sample.connector("x", from: "c", to: "d"),
        Sample.connector("y", from: "a", to: "b"),
        Sample.connector("z", from: "a", to: "c"),
      ],
      notes: [
        Sample.note("n1", at: Point(x: 300, y: 0)),
        Sample.note("n2", at: Point(x: 305, y: 5)),
        Sample.note("n3", at: Point(x: 310, y: 10)),
      ],
    )
  }

  /// The batch of the move with the named items selected, and the diagram once it is saved.
  static func reorder(
    _ move: OrderMove,
    selecting names: [String],
    in diagram: Diagram,
  ) throws -> (edits: [DiagramEdit], after: Diagram) {
    let edits = try ArrangeSample.session(selecting: names).reordering(
      move,
      on: DragSample.scene(of: diagram),
      of: diagram,
    )
    return try (edits, diagram.applying(edits))
  }

  /// Whether every shape is drawn after the frame that holds it.
  static func isEveryBoxInFrontOfItsGroup(in diagram: Diagram) -> Bool {
    let drawn = DragSample.scene(of: diagram).shapes.map(\.id)
    return diagram.shapes.allSatisfy { shape in
      guard
        let container = shape.container,
        let own = drawn.firstIndex(of: shape.id),
        let group = drawn.firstIndex(of: container)
      else {
        return shape.container == nil
      }

      return own > group
    }
  }

  @Test(arguments: cases)
  func `the selection moves to the end of its list, in its own order, and is drawn in that order`(
    reorder: Case,
  ) throws {
    let (edits, after) = try Self.reorder(
      reorder.move,
      selecting: reorder.selected,
      in: Self.stack(),
    )

    #expect(!edits.isEmpty)
    #expect(after.shapes.map(\.id.rawValue) == reorder.shapes)
    #expect(after.connectors.map(\.id.rawValue) == reorder.connectors)
    #expect(after.notes.map(\.id.rawValue) == reorder.notes)
    let scene = DragSample.scene(of: after)
    #expect(scene.shapes.map(\.id.rawValue) == reorder.drawn)
    #expect(scene.connectors.map(\.id.rawValue) == reorder.connectors)
    #expect(scene.notes.map(\.id.rawValue) == reorder.notes)
    #expect(Self.isEveryBoxInFrontOfItsGroup(in: after))
    let stack = try Self.stack()
    #expect(ArrangeSample.places(in: after) == ArrangeSample.places(in: stack))
  }

  @Test(
    arguments: [OrderMove.front, .back],
    [["x"], ["inner"], ["outer"], ["x", "y"], ["holder", "w"]],
  )
  func `whatever moves, every box is drawn in front of every group that holds it`(
    move: OrderMove,
    selected: [String],
  ) throws {
    let diagram = try DragSample.nested()

    let (_, after) = try Self.reorder(move, selecting: selected, in: diagram)

    #expect(Self.isEveryBoxInFrontOfItsGroup(in: after))
  }

  @Test
  func `a group sent to the back or brought to the front takes what it holds, at any depth`(
  ) throws {
    let diagram = try DragSample.nested()

    let (_, front) = try Self.reorder(.front, selecting: ["outer"], in: diagram)
    let (_, back) = try Self.reorder(.back, selecting: ["holder"], in: diagram)

    #expect(front.shapes.map(\.id.rawValue) == ["holder", "z", "w", "outer", "inner", "x", "y"])
    #expect(back.shapes.map(\.id.rawValue) == ["holder", "z", "outer", "inner", "x", "y", "w"])
  }

  @Test(
    arguments: [
      (OrderMove.front, ["d"]),
      (.front, ["n3", "z"]),
      (.back, ["g"]),
      (.back, ["g", "a"]),
      (.back, ["a"]),
      (.front, ["g", "c", "d"]),
      (.front, []),
      (.back, []),
    ],
  )
  func `when the order would not change there is nothing to save`(
    move: OrderMove,
    selected: [String],
  ) throws {
    let diagram = try Self.stack()

    let (edits, _) = try Self.reorder(move, selecting: selected, in: diagram)

    #expect(edits.isEmpty)
  }

  @Test(arguments: OrderMove.allCases)
  func `on a diagram never dragged nothing moves, and everything else is pinned where it was`(
    move: OrderMove,
  ) throws {
    let diagram = try DragSample.arranged()
    let before = ArrangeSample.places(in: diagram)

    let (edits, after) = try Self.reorder(
      move,
      selecting: [move == .front ? "a" : "e"],
      in: diagram,
    )

    #expect(!edits.isEmpty)
    #expect(ArrangeSample.places(in: after) == before)
    for edit in edits {
      if case let .move(_, to: position) = edit {
        #expect(position?.isPlacedByPerson == false)
      }
    }
    #expect(after.shapes.filter { $0.form != .frame }.allSatisfy { $0.position != nil })
    #expect(after.notes.allSatisfy { $0.position != nil })
  }

  @Test
  func `nothing is reordered while a gesture is under way`() throws {
    let diagram = try DragSample.placed()
    var session = CanvasSession()
    try session.doubleClick("a", of: diagram)
    try #require(session.isEditingText)

    let edits = session.reordering(.back, on: DragSample.scene(of: diagram), of: diagram)

    #expect(edits.isEmpty)
  }
}
