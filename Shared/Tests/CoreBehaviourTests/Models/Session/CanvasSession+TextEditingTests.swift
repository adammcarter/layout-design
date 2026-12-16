import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct CanvasSessionTextEditingTests {
  /// Where a double-click lands, and the edit it should start.
  struct Landing: CustomTestStringConvertible, Sendable {
    let name: String
    let item: String
    let part: EditedText
    let onLine: Bool

    var testDescription: String {
      onLine ? "the line of \(item)" : "\(name)"
    }
  }

  private static let landings = [
    Landing(name: "a box", item: "a", part: .shapeTitle, onLine: false),
    Landing(name: "a box with an icon", item: "i", part: .shapeTitle, onLine: false),
    Landing(name: "a note's card", item: "note-1", part: .noteText, onLine: false),
    Landing(name: "an arrow's label", item: "a--b", part: .connectorLabel, onLine: false),
    Landing(name: "the line", item: "b--i", part: .connectorLabel, onLine: true),
  ]

  /// The text the item holds in the diagram, for the part.
  private static func text(
    of item: String,
    _ part: EditedText,
    in diagram: Diagram,
  ) throws -> String {
    switch part {
    case .shapeTitle:
      try TextSample.shape(item, in: diagram).title
    case .noteText:
      try TextSample.note(item, in: diagram).text
    case .connectorLabel:
      try TextSample.connector(item, in: diagram).label
    }
  }

  @Test(arguments: landings)
  func `a double-click on a box, a card, a label or an unlabelled line edits that text`(
    landing: Landing,
  ) throws {
    let diagram = try TextSample.diagram()
    let scene = TextSample.scene(of: diagram)
    let point = try landing.onLine
      ? TextSample.onLine(of: landing.item, in: scene)
      : TextSample.middle(of: landing.item, in: scene)
    var session = CanvasSession()

    session.doubleClick(at: point, of: diagram)

    let edit = try #require(session.textEdit)
    #expect(edit.item.rawValue == landing.item)
    #expect(edit.part == landing.part)
    #expect(try edit.original == Self.text(of: landing.item, landing.part, in: diagram))
    #expect(session.isEditingText)
    #expect(try session.selection == [Sample.identifier(landing.item)])
  }

  @Test(arguments: [Point(x: 650, y: 250), Point(x: -500, y: -500), Point(x: 2000, y: 900)])
  func `a double-click on empty canvas or past the drawing starts nothing`(point: Point) throws {
    let diagram = try TextSample.diagram()
    try #require(TextSample.scene(of: diagram).item(at: point, reach: 6) == nil)
    var session = CanvasSession()

    session.doubleClick(at: point, of: diagram)

    #expect(session.textEdit == nil)
    #expect(!session.isEditingText)
  }

  @Test
  func `a double-click on a selected box's handle or its dot starts nothing`() throws {
    let diagram = try TextSample.diagram()
    let scene = TextSample.scene(of: diagram)
    let frame = try DragSample.frame(of: "b", in: scene)
    let selected = try scene.selecting(Sample.identifiers(["b"]))
    let dot = try LinkSample.dotCentre(in: selected, slop: CanvasSession.slop)
    let corner = Point(x: frame.maxX, y: frame.maxY)
    try #require(scene.item(at: corner, reach: 6) != nil)

    for point in [corner, dot] {
      var session = CanvasSession()
      session.click(at: frame.center, on: scene, of: diagram)
      session.handle(
        .doubleClicked(point: point, slop: CanvasSession.slop),
        on: scene,
        of: diagram,
      )

      #expect(session.textEdit == nil, "\(point)")
    }
  }

  @Test
  func `while editing, no drag, resize, link or selection box can start, and the edit stays`(
  ) throws {
    let diagram = try TextSample.diagram()
    let scene = TextSample.scene(of: diagram)
    var session = CanvasSession()
    try session.doubleClick("a", of: diagram)
    let editing = session
    let marked = scene.selecting(session.selection)
    let handle = try #require(marked.handles.first { $0.edge == .bottomRight }).point
    let dot = try LinkSample.dotCentre(in: marked, slop: CanvasSession.slop)
    let starts = try [
      TextSample.middle(of: "b", in: scene),
      TextSample.middle(of: "a", in: scene),
      handle,
      dot,
      Point(x: 650, y: 250),
    ]

    for start in starts {
      session.handle(
        .pressed(point: start, slop: CanvasSession.slop, extending: false),
        on: scene,
        of: diagram,
      )
      session.handle(.moved(to: DragSample.point(start, movedBy: 60, 40)), on: scene, of: diagram)

      #expect(!session.isDragging, "\(start)")
      #expect(!session.isLinking, "\(start)")
      #expect(session.selectionBox == nil, "\(start)")
      #expect(session.edits(on: diagram).isEmpty, "\(start)")
      session.handle(
        .released(point: DragSample.point(start, movedBy: 60, 40)),
        on: scene,
        of: diagram,
      )
      #expect(session == editing, "\(start)")
    }
  }

  @Test
  func `a second double-click while editing starts nothing new`() throws {
    let diagram = try TextSample.diagram()
    let scene = TextSample.scene(of: diagram)
    var session = CanvasSession()
    try session.doubleClick("a", of: diagram)
    let editing = session

    try session.handle(
      .doubleClicked(point: TextSample.middle(of: "b", in: scene), slop: CanvasSession.slop),
      on: scene,
      of: diagram,
    )

    #expect(session == editing)
  }

  @Test(arguments: [
    ("a", "Invoices"),
    ("note-1", "one\ntwo"),
    ("a--b", "sends"),
  ])
  func `ending with a new text holds one change of the item, and awaits the save`(
    name: String,
    text: String,
  ) throws {
    let diagram = try TextSample.diagram()
    var session = CanvasSession()
    try session.doubleClick(name, of: diagram)

    session.endTextEdit(.ended(text: text), on: diagram)

    let expected: DiagramEdit
    if var shape = diagram.shapes.first(where: { $0.id.rawValue == name }) {
      shape.title = text
      expected = .changeShape(shape)
    } else if var note = diagram.notes.first(where: { $0.id.rawValue == name }) {
      note.text = text
      expected = .changeNote(note)
    } else {
      var connector = try TextSample.connector(name, in: diagram)
      connector.label = text
      expected = .changeConnector(connector)
    }
    #expect(session.edits(on: diagram) == [expected])
    #expect(session.isAwaitingSave)
    #expect(session.isEditingText)
  }

  @Test(arguments: ["a", "note-1", "a--b"])
  func `ending with the same text, or cancelling, saves nothing and ends the edit`(
    name: String,
  ) throws {
    let diagram = try TextSample.diagram()
    for outcome in [TextEditOutcome.cancelled, .ended(text: "x")] {
      var session = CanvasSession()
      try session.doubleClick(name, of: diagram)
      let original = try #require(session.textEdit).original

      session.endTextEdit(outcome == .cancelled ? outcome : .ended(text: original), on: diagram)

      #expect(session.edits(on: diagram).isEmpty)
      #expect(!session.isAwaitingSave)
      #expect(!session.isEditingText)
      #expect(session.shown(diagram) == diagram)
    }
  }

  @Test
  func `a new label on an arrow that had none`() throws {
    let diagram = try TextSample.diagram()
    var session = CanvasSession()
    try session.doubleClick(
      at: TextSample.onLine(of: "b--i", in: TextSample.scene(of: diagram)),
      of: diagram,
    )

    session.endTextEdit(.ended(text: "pays"), on: diagram)

    var connector = try TextSample.connector("b--i", in: diagram)
    connector.label = "pays"
    #expect(session.edits(on: diagram) == [.changeConnector(connector)])
    let saved = try diagram.applying(session.edits(on: diagram))
    #expect(try TextSample.connector("b--i", in: saved).label == "pays")
  }

  @Test
  func `an empty text takes the label away`() throws {
    let diagram = try TextSample.diagram()
    var session = CanvasSession()
    try session.doubleClick("a--b", of: diagram)

    session.endTextEdit(.ended(text: ""), on: diagram)

    let saved = try diagram.applying(session.edits(on: diagram))
    #expect(try TextSample.connector("a--b", in: saved).label.isEmpty)
    let connector = try #require(DragSample.scene(of: saved).connectors.first {
      $0.id.rawValue == "a--b"
    })
    #expect(connector.label == nil)
  }

  @Test
  func `a note keeps its line breaks`() throws {
    let diagram = try TextSample.diagram()
    let text = "one\ntwo\n\nthree"
    var session = CanvasSession()
    try session.doubleClick("note-1", of: diagram)

    session.endTextEdit(.ended(text: text), on: diagram)

    let saved = try diagram.applying(session.edits(on: diagram))
    #expect(try TextSample.note("note-1", in: saved).text == text)
    let note = try #require(DragSample.scene(of: saved).notes.first)
    #expect(note.texts.map(\.text) == ["one", "two", "three"])
  }

  @Test(arguments: ["c", "e"])
  func `on a diagram never dragged, a new title moves nothing else, and the box keeps its corner`(
    name: String,
  ) throws {
    let diagram = try DragSample.arranged()
    let before = DragSample.scene(of: diagram)
    let frame = try DragSample.frame(of: name, in: before)
    let title = Sample.text(count: 40)
    var session = CanvasSession()
    session.doubleClick(at: frame.center, of: diagram)
    try #require(session.textEdit?.item.rawValue == name)

    session.endTextEdit(.ended(text: title), on: diagram)

    let after = DragSample.scene(of: session.shown(diagram))
    let edited = try DragSample.frame(of: name, in: after)
    let form = try TextSample.shape(name, in: diagram).form
    let fitted = try Sample.sceneShape(Sample.shape(name, form: form, title: title)).frame.size
    #expect(edited.origin == frame.origin)
    #expect(edited.size == fitted)
    #expect(edited.size != frame.size)
    for shape in before.shapes where shape.id.rawValue != name {
      #expect(
        try DragSample.frame(of: shape.id.rawValue, in: after) == shape.frame,
        "\(shape.id.rawValue)",
      )
    }
    #expect(after.notes.map(\.frame) == before.notes.map(\.frame))
    let saved = try diagram.applying(session.edits(on: diagram))
    #expect(try TextSample.shape(name, in: saved).position?.point == frame.origin)
    #expect(try TextSample.shape(name, in: saved).size == nil)
  }

  @Test
  func `once settled, the edit ends and the stored diagram shows`() throws {
    let diagram = try TextSample.diagram()
    var session = CanvasSession()
    try session.doubleClick("a", of: diagram)
    session.endTextEdit(.ended(text: "Invoices"), on: diagram)

    session.settle()

    #expect(!session.isEditingText)
    #expect(!session.isAwaitingSave)
    #expect(session.shown(diagram) == diagram)
  }

  @Test(arguments: ["a", "note-1", "a--b"])
  func `the edited item removed by an outside change ends the edit`(name: String) throws {
    let diagram = try TextSample.diagram()
    var session = CanvasSession()
    try session.doubleClick(name, of: diagram)
    let without = try diagram.applying([.remove(Sample.identifier(name))])

    session.follow(without)

    #expect(!session.isEditingText)
    #expect(session.edits(on: without).isEmpty)
  }

  @Test
  func `its text changed outside keeps the edit and the text it began with`() throws {
    let diagram = try TextSample.diagram()
    var session = CanvasSession()
    try session.doubleClick("a", of: diagram)
    var shape = try TextSample.shape("a", in: diagram)
    shape.title = "Changed outside"
    let changed = try diagram.applying([.changeShape(shape)])

    session.follow(changed)

    let edit = try #require(session.textEdit)
    #expect(edit.original == "Orders")
    let editor = DragSample.scene(of: changed).textEditor(for: edit, measurer: FixedWidthMeasurer())
    #expect(editor?.text == "Orders")
  }
}
