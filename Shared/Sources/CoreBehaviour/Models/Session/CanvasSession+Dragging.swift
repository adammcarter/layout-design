import CoreDiagram

public extension CanvasSession {
  /// The batch the drag under way would save now, by its travel clicked into line: a move for
  /// every shape and note it drags, placed by the person; for every note on a shape it moves,
  /// or on a connector both of whose ends it moves, the same travel, keeping whether a person
  /// placed the note; and, so
  /// that nothing moves by itself, one for every other shape and note with no saved place,
  /// where it was at the press, not placed by a person. Empty when no drag has gone past the
  /// slop, or it is back where it started. A frame that wraps what it holds gets no move of
  /// its own. For a resize under way it is the resize's batch instead: the shape's new size,
  /// its new place when that changed or it had none, and the same moves for every other
  /// shape and note with no saved place; nothing travels with it. For an arrow let go over
  /// a shape it is the arrow's batch instead: one connector made from `linkTemplate`, with a
  /// readable new id, from the shape it was drawn from to that shape, and the same moves for
  /// every shape and note with no saved place; empty while the arrow is still being drawn. For
  /// a text edit the person ended with a new text it is the text's batch instead: one change of
  /// the item, and the same moves for every shape and note with no saved place.
  func edits(on diagram: Diagram) -> [DiagramEdit] {
    drag?.edits(on: diagram)
      ?? resize?.edits(on: diagram)
      ?? linking?.edits(on: diagram, template: linkTemplate)
      ?? textEdit?.edits(on: diagram)
      ?? []
  }

  /// Whether a press on a shape, a note or a resize handle is under way, from the press until
  /// it is let go with nothing to save, or until its drop is settled.
  var isDragging: Bool {
    drag != nil || resize != nil
  }

  /// The diagram as the window shows it: with the drag's batch applied, or as it is when
  /// there is nothing to apply or the diagram's rules refuse it.
  func shown(_ diagram: Diagram) -> Diagram {
    let edits = edits(on: diagram)
    guard !edits.isEmpty, let moved = try? diagram.applying(edits) else {
      return diagram
    }

    return moved
  }

  /// Whether the press under way began on a resize handle, from the press until it is let
  /// go with nothing to save, or until its drop is settled.
  var isResizing: Bool {
    resize != nil
  }

  /// Ends the drag, resize, arrow or text edit that was dropped, once its edits are committed
  /// or refused: the window shows the committed diagram again.
  mutating func settle() {
    drag = nil
    resize = nil
    linking = nil
    textEdit = nil
    isAwaitingSave = false
  }
}
