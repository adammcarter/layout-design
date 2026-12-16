import CoreDiagram
import CoreGeometry
import CoreLayout

extension DiagramScene.ShapeFrames {
  /// Whether the shapes are arranged: none has a place, and no frame that holds shapes has a
  /// size of its own. Shapes added to a diagram that is already placed land beside their
  /// neighbours instead, and the shapes of a diagram with nothing placed but a sized frame
  /// that holds some are parked.
  static func isArrangeable(_ shapes: [DiagramShape]) -> Bool {
    let containerIdentifiers = Set(shapes.compactMap(\.container))
    return shapes.allSatisfy { shape in
      shape.position == nil && (shape.size == nil || !containerIdentifiers.contains(shape.id))
    }
  }

  /// Arranges every shape in ranks along the diagram's flow, its connectors as the links,
  /// each with the room its label takes. A frame that holds shapes is arranged as a group
  /// round them, with the frame's padding; one that holds nothing is a shape of its size.
  mutating func arrange(
    _ diagram: Diagram,
    measurer: some TextMeasuring,
  ) {
    let shapes = diagram.shapes
    var places: [ItemIdentifier: Int] = [:]
    for (place, shape) in shapes.enumerated() {
      places[shape.id] = place
    }

    let links = diagram.connectors.compactMap { connector -> ArrangementLink? in
      guard let from = places[connector.from], let to = places[connector.to] else {
        return nil
      }

      return ArrangementLink(
        from: from,
        to: to,
        label: SceneConnector.labelSize(of: connector, measurer: measurer),
      )
    }
    let arrangement = Arrangement(
      of: shapes.map { shape in
        ArrangementBox(
          size: ShapeMetrics.size(of: shape, measurer: measurer),
          container: shape.container.flatMap { places[$0] },
        )
      },
      joinedBy: links,
      flow: diagram.direction == .down ? .down : .right,
      groupPadding: ShapeMetrics.framePaddings,
    )

    for (shape, frame) in zip(shapes, arrangement.frames) {
      place(shape, in: frame)
    }
  }
}
