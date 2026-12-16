import CoreDiagram
import MCP

/// One note add_note or set_diagram was asked for: its words, and the id of the box or arrow it
/// is about, if any.
struct NoteRequest: Equatable {
  let text: String
  let about: String?

  init(_ fields: [String: Value]) throws(ItemRefusal) {
    text = fields["text"]?.stringValue ?? ""
    about = fields["about"]?.stringValue

    guard !text.allSatisfy(\.isWhitespace) else {
      throw .noteWithoutText
    }
  }

  /// The note, pinned to what it is about, waiting to be placed.
  func makeNote(id: ItemIdentifier) throws(DiagramError) -> DiagramNote {
    var target: ItemIdentifier?
    if let about {
      target = try ItemIdentifier(validating: about)
    }

    return DiagramNote(
      id: id,
      text: text,
      pinnedTo: target,
      position: nil,
    )
  }
}
