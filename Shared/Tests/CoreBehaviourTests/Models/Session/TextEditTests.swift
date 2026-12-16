import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// A text edit's batch while the text is typed: what the window shows at every change, and
/// what the end saves.
struct TextEditTests {
  /// A session editing the named item's text, double-clicked on its middle, over the text
  /// sample, or, for `c`, over a diagram never dragged; and that diagram.
  private static func editing(_ name: String) throws -> (session: CanvasSession, diagram: Diagram) {
    let stored = try name == "c" ? DragSample.arranged() : TextSample.diagram()
    var session = CanvasSession()
    try session.doubleClick(name, of: stored)
    try #require(session.textEdit?.item.rawValue == name)
    return (session, stored)
  }

  /// The change of the item the text edit of the named item makes, typed to the text.
  private static func change(
    of name: String,
    to text: String,
    in diagram: Diagram,
  ) throws -> DiagramEdit {
    if var shape = diagram.shapes.first(where: { $0.id.rawValue == name }) {
      shape.title = text
      return .changeShape(shape)
    }
    if var note = diagram.notes.first(where: { $0.id.rawValue == name }) {
      note.text = text
      return .changeNote(note)
    }
    var connector = try TextSample.connector(name, in: diagram)
    connector.label = text
    return .changeConnector(connector)
  }

  @Test(arguments: [
    ("a", "Invoices and refunds"),
    ("i", "Pay"),
    ("note-1", "one\ntwo\nthree"),
    ("a--b", "sends every order"),
  ])
  func `each change of the text is shown at once, as the diagram with that text, awaiting nothing`(
    name: String,
    text: String,
  ) throws {
    let diagram = try TextSample.diagram()
    var session = CanvasSession()
    try session.doubleClick(name, of: diagram)

    for end in text.indices.dropFirst() + [text.endIndex] {
      let typed = String(text[..<end])
      session.endTextEdit(.changed(text: typed), on: diagram)

      let change = try Self.change(of: name, to: typed, in: diagram)
      #expect(session.edits(on: diagram) == [change], "\(typed)")
      #expect(try session.shown(diagram) == diagram.applying([change]), "\(typed)")
      #expect(session.isEditingText)
      #expect(!session.isAwaitingSave)
    }
  }

  @Test(arguments: [
    ("a", "Invoices and refunds"),
    ("i", "Pay"),
    ("g", "Billing and more"),
    ("note-1", "one\ntwo\nthree"),
    ("a--b", "sends every order"),
  ])
  func `as it is typed the item keeps its corner or its label point, and every other item stays`(
    name: String,
    text: String,
  ) throws {
    let diagram = try TextSample.diagram()
    let before = TextSample.scene(of: diagram)
    var session = CanvasSession()
    let point = try name == "g" ? Point(x: 800, y: 400) : TextSample.middle(of: name, in: before)
    session.doubleClick(at: point, of: diagram)
    try #require(session.textEdit?.item.rawValue == name)

    for end in text.indices.dropFirst() + [text.endIndex] {
      let typed = String(text[..<end])
      session.endTextEdit(.changed(text: typed), on: diagram)

      let after = TextSample.scene(of: session.shown(diagram))
      let saved = try diagram.applying([Self.change(of: name, to: typed, in: diagram)])
      let expected = TextSample.scene(of: saved)
      #expect(after == expected, "\(typed)")
      for shape in before.shapes {
        let shown = try DragSample.frame(of: shape.id.rawValue, in: after)
        if shape.id.rawValue == name {
          #expect(shown.origin == shape.frame.origin, "\(typed)")
        } else {
          #expect(shown == shape.frame, "\(shape.id.rawValue) \(typed)")
        }
      }
      for note in before.notes {
        let shown = try #require(after.notes.first { $0.id == note.id })
        #expect(shown.frame.origin == note.frame.origin, "\(typed)")
        if note.id.rawValue != name {
          #expect(shown.frame == note.frame, "\(typed)")
        }
      }
      if let connector = before.connectors.first(where: { $0.id.rawValue == name }) {
        let shown = try #require(after.connectors.first { $0.id == connector.id })
        #expect(shown.labelPoint == connector.labelPoint, "\(typed)")
      }
    }
  }

  @Test(arguments: ["c", "e"])
  func `on a diagram never dragged, the first changed character pins every other shape and note`(
    name: String,
  ) throws {
    let diagram = try DragSample.arranged()
    let before = DragSample.scene(of: diagram)
    let frame = try DragSample.frame(of: name, in: before)
    let title = Sample.text(count: 40)
    var session = CanvasSession()
    session.doubleClick(at: frame.center, of: diagram)
    try #require(session.textEdit?.item.rawValue == name)

    for count in 1 ... title.count {
      session.endTextEdit(.changed(text: String(title.prefix(count))), on: diagram)

      let after = DragSample.scene(of: session.shown(diagram))
      #expect(try DragSample.frame(of: name, in: after).origin == frame.origin, "\(count)")
      for shape in before.shapes where shape.id.rawValue != name {
        #expect(
          try DragSample.frame(of: shape.id.rawValue, in: after) == shape.frame,
          "\(shape.id.rawValue) \(count)",
        )
      }
      #expect(after.notes.map(\.frame) == before.notes.map(\.frame), "\(count)")
    }
  }

  @Test(arguments: ["a", "note-1", "a--b", "c"])
  func `typed back to the text it began with, it shows the stored diagram and pins nothing`(
    name: String,
  ) throws {
    let start = try Self.editing(name)
    var session = start.session
    let stored = start.diagram
    let original = try #require(session.textEdit).original

    session.endTextEdit(.changed(text: original + "x"), on: stored)
    session.endTextEdit(.changed(text: original), on: stored)

    #expect(session.edits(on: stored).isEmpty)
    #expect(session.shown(stored) == stored)
    #expect(session.isEditingText)
  }

  @Test(arguments: ["a", "note-1", "a--b", "c"])
  func `the batch saved is the last one shown`(name: String) throws {
    let start = try Self.editing(name)
    var session = start.session
    let stored = start.diagram
    for typed in ["I", "In", "Inv"] {
      session.endTextEdit(.changed(text: typed), on: stored)
    }
    let shownLast = session.shown(stored)
    let editsLast = session.edits(on: stored)

    session.endTextEdit(.ended(text: "Inv"), on: stored)

    #expect(session.isAwaitingSave)
    #expect(session.edits(on: stored) == editsLast)
    #expect(try stored.applying(session.edits(on: stored)) == shownLast)
    #expect(session.shown(stored) == shownLast)
  }

  @Test
  func `a change while its save is awaited, or with no edit under way, does nothing`() throws {
    let diagram = try TextSample.diagram()
    var idle = CanvasSession()
    idle.endTextEdit(.changed(text: "x"), on: diagram)
    #expect(idle == CanvasSession())

    var session = CanvasSession()
    try session.doubleClick("a", of: diagram)
    session.endTextEdit(.ended(text: "Invoices"), on: diagram)
    let awaiting = session

    session.endTextEdit(.changed(text: "Other"), on: diagram)

    #expect(session == awaiting)
  }

  @Test(arguments: ["a", "note-1", "a--b", "c"])
  func `a cancel after typing shows the stored diagram again and saves nothing`(
    name: String,
  ) throws {
    let start = try Self.editing(name)
    var session = start.session
    let stored = start.diagram
    session.endTextEdit(.changed(text: "Inv"), on: stored)
    try #require(session.shown(stored) != stored)

    session.endTextEdit(.cancelled, on: stored)

    #expect(session.edits(on: stored).isEmpty)
    #expect(session.shown(stored) == stored)
    #expect(!session.isEditingText)
    #expect(!session.isAwaitingSave)
  }
}
