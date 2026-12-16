import CoreDiagram

public extension CanvasSession {
  /// Whether nothing is under way: no press, no drop awaiting its save and no text edit.
  var isAtRest: Bool {
    !isPressing && !isAwaitingSave && textEdit == nil
  }

  /// The fragment Copy takes from the selection of the stored diagram, drawn as the scene
  /// (`DiagramFragment.init(copying:of:on:)`); none when nothing selected is copied, and
  /// whenever the session is not at rest.
  func copying(
    on scene: DiagramScene,
    of diagram: Diagram,
  ) -> DiagramFragment? {
    guard isAtRest else {
      return nil
    }

    return DiagramFragment(copying: selection, of: diagram, on: scene)
  }

  /// Selects exactly what a saved paste added: its shapes, connectors, notes and figures.
  mutating func pasted(_ edits: [DiagramEdit]) {
    selection = Set(edits.compactMap { edit in
      switch edit {
      case let .addShape(shape):
        shape.id
      case let .addConnector(connector):
        connector.id
      case let .addNote(note):
        note.id
      case let .addFigure(figure):
        figure.id
      default:
        nil
      }
    })
  }
}
