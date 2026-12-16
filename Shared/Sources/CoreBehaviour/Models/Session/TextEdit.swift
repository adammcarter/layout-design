import CoreDiagram
import CoreGeometry

/// A text being edited in place: the item, which of its texts it is, the text as it was when
/// the edit began, and where every shape and note of the scene was then.
public struct TextEdit: Equatable, Sendable {
  /// The shape, note or connector whose text is being edited.
  public let item: ItemIdentifier

  /// Which of the item's texts it is.
  public let part: EditedText

  /// The text as it was when the edit began.
  public let original: String

  /// Every shape's frame origin and every note's card origin when the edit began.
  let origins: [ItemIdentifier: Point]

  /// The text the control holds, once the person has changed it.
  var typed: String?

  /// The text as it is now: as typed, or as it was when the edit began.
  public var text: String {
    typed ?? original
  }

  /// The batch that saves the typed text, and that shows it while it is typed: one change of
  /// the item as the diagram holds it now, with the typed text in place of its title, text or
  /// label (an empty label is none), then, so that nothing moves by itself, one move for every
  /// shape and note with no saved place, where it was when the edit began, not placed by a
  /// person. Empty until the person changes the text, when the typed text is the text the edit
  /// began with, or when the diagram no longer has the item.
  func edits(on diagram: Diagram) -> [DiagramEdit] {
    guard let typed, typed != original, let change = change(to: typed, on: diagram) else {
      return []
    }

    return [change] + UnplacedPins.edits(on: diagram, origins: origins)
  }

  /// The item as the diagram holds it, with the text in place of the edited one.
  private func change(
    to text: String,
    on diagram: Diagram,
  ) -> DiagramEdit? {
    switch part {
    case .shapeTitle:
      guard var shape = diagram.shapes.first(where: { $0.id == item }) else {
        return nil
      }

      shape.title = text
      return .changeShape(shape)
    case .noteText:
      guard var note = diagram.notes.first(where: { $0.id == item }) else {
        return nil
      }

      note.text = text
      return .changeNote(note)
    case .connectorLabel:
      guard var connector = diagram.connectors.first(where: { $0.id == item }) else {
        return nil
      }

      connector.label = text
      return .changeConnector(connector)
    }
  }
}
