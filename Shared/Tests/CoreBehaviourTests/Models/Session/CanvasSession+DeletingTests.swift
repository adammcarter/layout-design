import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Select All, and the batch that deletes the selection.
struct CanvasSessionDeletingTests {
  /// What can be under way when Delete is chosen.
  enum Gesture: CaseIterable {
    case drag
    case resize
    case link
    case selectionBox
    case textEdit
    case dropAwaitingSave
  }

  /// A session with the named items selected, one click each, Shift held after the first.
  private static func selecting(
    _ names: [String],
    of diagram: Diagram,
  ) throws -> CanvasSession {
    let scene = DragSample.scene(of: diagram)
    var session = CanvasSession()
    for (index, name) in names.enumerated() {
      try session.click(
        at: TextSample.middle(of: name, in: scene),
        extending: index > 0,
        on: scene,
        of: diagram,
      )
    }
    return session
  }

  /// The move that holds the item where the scene drew it, not placed by a person.
  private static func pin(
    _ name: String,
    in scene: DiagramScene,
  ) throws -> DiagramEdit {
    let shape = scene.shapes.first { $0.id.rawValue == name }
    let note = scene.notes.first { $0.id.rawValue == name }
    let origin = try #require(shape?.frame.origin ?? note?.frame.origin)
    return try .move(
      Sample.identifier(name),
      to: DiagramPosition(point: origin, isPlacedByPerson: false),
    )
  }

  @Test
  func `select all selects every shape, note and connector, and nothing else`() throws {
    let diagram = try DragSample.arranged()
    let scene = DragSample.scene(of: diagram)
    var session = CanvasSession()

    session.selectAll(in: scene)

    let everything = diagram.shapes.map(\.id) + diagram.connectors.map(\.id) + diagram.notes
      .map(\.id)
    #expect(session.selection == Set(everything))
    #expect(session.selection.count == 16)
  }

  @Test
  func `select all on an empty diagram selects nothing, whatever was selected before`() throws {
    let diagram = try DragSample.arranged()
    var session = try Self.selecting(["b"], of: diagram)
    let empty = Diagram(title: "Empty", direction: .down)

    session.selectAll(in: DragSample.scene(of: empty))

    #expect(session.selection.isEmpty)
  }

  @Test
  func `deleting everything removes each item still there at its turn, and pins nothing`(
  ) throws {
    let diagram = try DragSample.arranged()
    var session = CanvasSession()
    session.selectAll(in: DragSample.scene(of: diagram))

    let edits = session.deletion(on: DragSample.scene(of: diagram), of: diagram)

    let removed = ["outer", "inner", "a", "b", "c", "d", "e", "sized", "note-3"]
    #expect(try edits == removed.map { name in try .remove(Sample.identifier(name)) })
    #expect(try diagram.applying(edits).shapes.isEmpty)
  }

  @Test
  func `deleting two boxes removes each and pins every other unplaced box and note`() throws {
    let diagram = try DragSample.arranged()
    let scene = DragSample.scene(of: diagram)
    let session = try Self.selecting(["b", "c"], of: diagram)

    let edits = session.deletion(on: scene, of: diagram)

    let expected = try [
      .remove(Sample.identifier("b")),
      .remove(Sample.identifier("c")),
      Self.pin("a", in: scene),
      Self.pin("d", in: scene),
      Self.pin("e", in: scene),
      Self.pin("sized", in: scene),
      Self.pin("note-3", in: scene),
    ]
    #expect(edits == expected)
  }

  @Test
  func `a box selected with its own arrow and note is one removal`() throws {
    let diagram = try DragSample.arranged()
    let scene = DragSample.scene(of: diagram)
    let session = try Self.selecting(["b", "note-1", "a--b"], of: diagram)
    try #require(session.selection.count == 3)

    let edits = session.deletion(on: scene, of: diagram)

    let removals = edits.filter { edit in
      if case .remove = edit {
        return true
      }
      return false
    }
    #expect(try removals == [.remove(Sample.identifier("b"))])
    #expect(throws: Never.self) {
      try diagram.applying(edits)
    }
  }

  @Test
  func `a selected item the diagram no longer has is left out, leaving an empty batch`(
  ) throws {
    let diagram = try DragSample.arranged()
    let session = try Self.selecting(["c"], of: diagram)
    let withoutC = try diagram.applying([.remove(Sample.identifier("c"))])

    let edits = session.deletion(on: DragSample.scene(of: withoutC), of: withoutC)

    #expect(edits.isEmpty)
  }

  @Test
  func `with nothing selected the batch is empty`() throws {
    let diagram = try DragSample.arranged()

    let edits = CanvasSession().deletion(on: DragSample.scene(of: diagram), of: diagram)

    #expect(edits.isEmpty)
  }

  @Test
  func `on a diagram never dragged, deleting a box leaves every other box and note where it was`(
  ) throws {
    let diagram = try DragSample.arranged()
    let scene = DragSample.scene(of: diagram)
    let session = try Self.selecting(["c"], of: diagram)

    let after = try DragSample.scene(of: diagram.applying(session.deletion(on: scene, of: diagram)))

    var expectedShapes = Sample.frames(in: scene)
    expectedShapes["c"] = nil
    #expect(Sample.frames(in: after) == expectedShapes)
    let notesBefore = scene.notes.filter { $0.id.rawValue != "note-2" }.map(\.frame)
    #expect(after.notes.map(\.frame) == notesBefore)
    #expect(after.notes.count == 2)
  }

  @Test(arguments: Gesture.allCases)
  func `nothing is deleted while a gesture or a text edit is under way`(gesture: Gesture) throws {
    let diagram = try DragSample.placed()
    let scene = DragSample.scene(of: diagram)
    var session = try Self.selecting(["b"], of: diagram)
    let middle = try DragSample.middle(of: "b", in: scene)
    let away = DragSample.point(middle, movedBy: 30, 30)
    switch gesture {
    case .drag:
      session.drag(from: middle, through: [away], of: diagram)
    case .resize:
      try session.resize("b", from: .bottomRight, by: Point(x: 20, y: 20), of: diagram)
    case .link:
      try session.link(from: "b", through: [Point(x: -200, y: -200)], of: diagram)
    case .selectionBox:
      session.drag(
        from: Point(x: -500, y: -500),
        through: [Point(x: -480, y: -480)],
        extending: true,
        of: diagram,
      )
    case .textEdit:
      try session.doubleClick("b", of: diagram)
    case .dropAwaitingSave:
      session.drop(from: middle, through: [away], of: diagram)
      try #require(session.isAwaitingSave)
    }
    try #require(!session.selection.isEmpty)

    #expect(session.deletion(on: scene, of: diagram).isEmpty)
  }
}
