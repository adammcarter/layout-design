import CoreBehaviour
import CoreDiagram
import Testing

/// What is selected once a text edit is over: nothing, so the person sees it has ended.
struct TextEditDeselectingTests {
  /// The text the named item holds in the diagram: a shape's title, a note's text or a
  /// connector's label.
  private static func text(
    of name: String,
    in diagram: Diagram,
  ) throws -> String {
    if let shape = diagram.shapes.first(where: { $0.id.rawValue == name }) {
      return shape.title
    }
    if let note = diagram.notes.first(where: { $0.id.rawValue == name }) {
      return note.text
    }
    return try TextSample.connector(name, in: diagram).label
  }

  @Test(arguments: ["a", "note-1", "a--b"])
  func `while its text is edited the item is the selection`(name: String) throws {
    let diagram = try TextSample.diagram()
    var session = CanvasSession()

    try session.doubleClick(name, of: diagram)
    session.endTextEdit(.changed(text: "typed"), on: diagram)

    #expect(session.selection.map(\.rawValue) == [name])
  }

  @Test(arguments: ["a", "note-1", "a--b"])
  func `an edit cancelled leaves nothing selected`(name: String) throws {
    let diagram = try TextSample.diagram()
    var session = CanvasSession()
    try session.doubleClick(name, of: diagram)
    session.endTextEdit(.changed(text: "typed"), on: diagram)

    session.endTextEdit(.cancelled, on: diagram)

    #expect(session.selection.isEmpty)
    #expect(!session.isEditingText)
  }

  @Test(arguments: ["a", "note-1", "a--b"])
  func `an edit ended with the same text leaves nothing selected`(name: String) throws {
    let diagram = try TextSample.diagram()
    var session = CanvasSession()
    try session.doubleClick(name, of: diagram)

    try session.endTextEdit(.ended(text: Self.text(of: name, in: diagram)), on: diagram)

    #expect(session.selection.isEmpty)
    #expect(!session.isEditingText)
  }

  @Test(arguments: ["a", "note-1", "a--b"])
  func `an edit ended with a new text leaves nothing selected, before its save and after`(
    name: String,
  ) throws {
    let diagram = try TextSample.diagram()
    var session = CanvasSession()
    try session.doubleClick(name, of: diagram)

    session.endTextEdit(.ended(text: "typed"), on: diagram)

    #expect(session.isAwaitingSave)
    #expect(session.selection.isEmpty)
    session.settle()
    #expect(session.selection.isEmpty)
  }
}
