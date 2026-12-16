import CoreDiagram

public extension CanvasSession {
  /// The batch that changes shapes and connectors of the stored diagram, drawn as the scene, to
  /// the ones given, each found by its id: one change for each that differs from how it is
  /// stored, shapes first, each in the order given, then, so that nothing moves by itself, one
  /// move for every shape and note with no saved place, where the scene drew it, not placed by a
  /// person. One the diagram does not have changes nothing. Empty when nothing would change, the
  /// diagram's rules refuse the batch, or anything is under way.
  func changes(
    shapes: [DiagramShape],
    connectors: [DiagramConnector],
    on scene: DiagramScene,
    of diagram: Diagram,
  ) -> [DiagramEdit] {
    guard isAtRest else {
      return []
    }

    let shapeEdits = shapes.compactMap { shape -> DiagramEdit? in
      let stored = diagram.shapes.first { $0.id == shape.id }
      return stored.map { $0 != shape } == true ? .changeShape(shape) : nil
    }
    let connectorEdits = connectors.compactMap { connector -> DiagramEdit? in
      let stored = diagram.connectors.first { $0.id == connector.id }
      return stored.map { $0 != connector } == true ? .changeConnector(connector) : nil
    }
    let changes = shapeEdits + connectorEdits
    guard !changes.isEmpty else {
      return []
    }

    let edits = changes + UnplacedPins.edits(on: diagram, origins: Self.origins(in: scene))
    guard (try? diagram.applying(edits)) != nil else {
      return []
    }

    return edits
  }
}
