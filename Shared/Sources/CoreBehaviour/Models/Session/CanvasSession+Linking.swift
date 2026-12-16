import CoreDiagram

public extension CanvasSession {
  /// The arrow being drawn from the dot of the one selected shape, while the button is down
  /// and once the pointer has moved: a line from the dot's centre to the pointer, and the
  /// shape it would join. None at rest and once let go.
  var link: SceneLink? {
    isPressing ? linking?.preview : nil
  }

  /// Whether a press on a shape's dot is under way, from the press until it is let go with
  /// nothing to save, or until its drop is settled.
  var isLinking: Bool {
    linking != nil
  }

  /// The store saved the edits of the drop under way: a connector they add, as an arrow drawn
  /// from a dot does, becomes the whole selection; a drag's or a resize's change none.
  mutating func saved(_ edits: [DiagramEdit]) {
    for edit in edits {
      if case let .addConnector(connector) = edit {
        selection = [connector.id]
      }
    }
  }
}
