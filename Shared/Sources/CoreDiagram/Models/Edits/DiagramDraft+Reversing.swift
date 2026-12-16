extension DiagramDraft {
  /// The edits that take the edit back, made on the draft as it is before the edit, given the
  /// draft after it: one edit for each sort of edit but a removal, whose reverse puts back
  /// everything it took (`restoring(removedIn:)`).
  func reverse(
    of edit: DiagramEdit,
    leadingTo after: DiagramDraft,
  ) throws(DiagramError) -> [DiagramEdit] {
    switch edit {
    case .setTitle:
      [.setTitle(title)]
    case .setDirection:
      [.setDirection(direction)]
    case .addShape, .insertShape, .addConnector, .insertConnector, .addNote, .insertNote,
         .addFigure, .insertFigure:
      Self.reverseAdd(edit)
    case let .move(identifier, _):
      try [.move(identifier, to: position(of: identifier))]
    case let .resize(identifier, _):
      try [.resize(identifier, to: shapes[shapeIndex(identifier)].size)]
    case .remove:
      restoring(removedIn: after)
    case let .reorder(identifier, _):
      try [.reorder(identifier, place: place(of: identifier))]
    case .changeShape, .changeConnector, .changeNote, .changeFigure:
      try reverseChange(edit)
    }
  }

  /// An add is taken back by removing what it added.
  private static func reverseAdd(_ edit: DiagramEdit) -> [DiagramEdit] {
    switch edit {
    case let .addShape(shape), let .insertShape(shape, _):
      [.remove(shape.id)]
    case let .addConnector(connector), let .insertConnector(connector, _):
      [.remove(connector.id)]
    case let .addNote(note), let .insertNote(note, _):
      [.remove(note.id)]
    case let .addFigure(figure), let .insertFigure(figure, _):
      [.remove(figure.id)]
    default:
      []
    }
  }

  private func reverseChange(_ edit: DiagramEdit) throws(DiagramError) -> [DiagramEdit] {
    switch edit {
    case let .changeShape(shape):
      try [.changeShape(shapes[shapeIndex(shape.id)])]
    case let .changeConnector(connector):
      try [.changeConnector(connectors[connectorIndex(connector.id)])]
    case let .changeNote(note):
      try [.changeNote(notes[noteIndex(note.id)])]
    case let .changeFigure(figure):
      try [.changeFigure(figures[figureIndex(figure.id)])]
    default:
      []
    }
  }

  private func position(of identifier: ItemIdentifier) throws(DiagramError) -> DiagramPosition? {
    switch try sort(of: identifier) {
    case .note:
      try notes[noteIndex(identifier)].position
    case .figure:
      try figures[figureIndex(identifier)].position
    case .shape, .connector:
      try shapes[shapeIndex(identifier)].position
    }
  }
}
