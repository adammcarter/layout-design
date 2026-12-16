import CoreDiagram
import CoreGeometry

public extension CanvasSession {
  /// Starts editing the text of the named item of the stored diagram, drawn as the scene, as
  /// a double-click on it does: a shape's title, a note's text or a connector's label, which
  /// then is the whole selection. Nothing starts when the diagram has no such item, while a
  /// text is already being edited, or while a drop awaits its save.
  mutating func beginTextEdit(
    of item: ItemIdentifier,
    on scene: DiagramScene,
    of diagram: Diagram,
  ) {
    guard !isAwaitingSave, textEdit == nil, let text = Self.text(of: item, in: diagram) else {
      return
    }

    textEdit = TextEdit(
      item: item,
      part: text.part,
      original: text.text,
      origins: Self.origins(in: scene),
    )
    selection = [item]
  }

  /// Whether a text is being edited in place, from the double-click until the edit ends with
  /// nothing to save, or until its save is settled.
  var isEditingText: Bool {
    textEdit != nil
  }

  /// The text control over the item reported as the outcome says, over the stored diagram. A
  /// change keeps the text as typed, which `shown(_:)` shows at once, as the save would. An
  /// end with a new text awaits its save (`edits(on:)`, then `settle()`); the same text, or a
  /// cancel, ends the edit with nothing to save, and the stored diagram shows again. However
  /// it ends, the item is no longer selected, so the person sees the edit is over. Nothing
  /// happens when no edit is under way or a save is already awaited.
  mutating func endTextEdit(
    _ outcome: TextEditOutcome,
    on diagram: Diagram,
  ) {
    guard !isAwaitingSave, textEdit != nil else {
      return
    }

    switch outcome {
    case let .changed(text):
      textEdit?.typed = text
    case .cancelled:
      textEdit = nil
      selection = []
    case let .ended(text):
      textEdit?.typed = text
      selection = []
      if edits(on: diagram).isEmpty {
        textEdit = nil
      } else {
        isAwaitingSave = true
      }
    }
  }
}

extension CanvasSession {
  /// Starts editing the text of the topmost item under the point
  /// (`DiagramScene.item(at:reach:)`, a connector's line hit within twice the slop): a shape's
  /// title, a note's text or a connector's label, which then is the whole selection. Nothing
  /// starts on empty canvas, or within reach of a handle or the dot of the selection.
  mutating func startTextEdit(
    at point: Point,
    slop: Double,
    on scene: DiagramScene,
    of diagram: Diagram,
  ) {
    guard
      handle(at: point, slop: slop, on: scene) == nil,
      dot(at: point, slop: slop, on: scene) == nil,
      let item = scene.item(at: point, reach: 2 * slop)
    else {
      return
    }

    beginTextEdit(of: item, on: scene, of: diagram)
  }

  /// Which text of the item is edited, and what it holds in the diagram.
  private static func text(
    of item: ItemIdentifier,
    in diagram: Diagram,
  ) -> (part: EditedText, text: String)? {
    if let shape = diagram.shapes.first(where: { $0.id == item }) {
      return (.shapeTitle, shape.title)
    }
    if let note = diagram.notes.first(where: { $0.id == item }) {
      return (.noteText, note.text)
    }
    if let connector = diagram.connectors.first(where: { $0.id == item }) {
      return (.connectorLabel, connector.label)
    }
    return nil
  }
}
