import CoreDiagram

public extension CanvasSession {
  /// The batch that joins the two selected shapes, over the stored diagram drawn as the scene:
  /// one connector made from `linkTemplate`, with a readable new id, from the shape that comes
  /// first along the diagram's flow to the other (by the middle of each frame: the smaller x
  /// for a diagram flowing right, the smaller y for one flowing down; a tie goes by the other
  /// axis, then by id), then, so that nothing moves by itself, one move for every shape and
  /// note with no saved place, where the scene drew it, not placed by a person. None unless
  /// the selection is exactly two shapes and there is a template, and whenever the session is
  /// not at rest.
  func connection(
    on scene: DiagramScene,
    of diagram: Diagram,
  ) -> Insertion? {
    let shapes = Set(diagram.shapes.map(\.id))
    let ends = scene.shapes.filter { shape in
      selection.contains(shape.id) && shapes.contains(shape.id)
    }
    guard isAtRest, selection.count == 2, ends.count == 2, var connector = linkTemplate else {
      return nil
    }

    let isDown = diagram.direction == .down
    let ordered = ends.sorted { first, second in
      let one = first.frame.center
      let other = second.frame.center
      let keys = isDown ? (one.y, one.x, other.y, other.x) : (one.x, one.y, other.x, other.y)
      if keys.0 != keys.2 {
        return keys.0 < keys.2
      }
      if keys.1 != keys.3 {
        return keys.1 < keys.3
      }
      return first.id.rawValue < second.id.rawValue
    }
    connector.from = ordered[0].id
    connector.to = ordered[1].id
    connector.id = diagram.newConnectorIdentifier(from: connector.from, to: connector.to)
    return Self.insertion(
      adding: .addConnector(connector),
      item: connector.id,
      and: UnplacedPins.edits(on: diagram, origins: Self.origins(in: scene)),
      to: diagram,
    )
  }
}
