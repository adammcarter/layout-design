import CoreDiagram

public extension CanvasSession {
  /// Whether the selection can be deleted now: something is selected, and no press, drop
  /// awaiting its save or text edit is under way.
  var canDelete: Bool {
    !selection.isEmpty && isAtRest
  }

  /// Selects every shape, note, connector and figure of the scene, and nothing else.
  mutating func selectAll(in scene: DiagramScene) {
    selection = Set(
      scene.shapes.map(\.id) + scene.notes.map(\.id) + scene.connectors.map(\.id)
        + scene.figures.map(\.id),
    )
  }

  /// The batch that deletes the selection from the stored diagram, drawn as the scene: one removal
  /// for each selected item the diagram still has when its turn comes, shapes first, then
  /// connectors, then notes, each in the diagram's order, so an item that an earlier removal took
  /// with it gets none of its own, and figures last; then, so that nothing moves by itself, one
  /// move for every shape, note and figure left with no saved place, where the scene drew it, not
  /// placed by a person. Empty when nothing selected is left to remove, and whenever `canDelete` is
  /// false.
  func deletion(
    on scene: DiagramScene,
    of diagram: Diagram,
  ) -> [DiagramEdit] {
    guard canDelete else {
      return []
    }

    let order = diagram.shapes.map(\.id) + diagram.connectors.map(\.id) + diagram.notes.map(\.id)
      + diagram.figures.map(\.id)
    var remaining = diagram
    var removals: [DiagramEdit] = []
    for item in order where selection.contains(item) {
      let removal = DiagramEdit.remove(item)
      guard let next = try? remaining.applying([removal]) else {
        continue
      }

      remaining = next
      removals.append(removal)
    }
    guard !removals.isEmpty else {
      return []
    }

    return removals + UnplacedPins.edits(on: remaining, origins: Self.origins(in: scene))
  }
}
