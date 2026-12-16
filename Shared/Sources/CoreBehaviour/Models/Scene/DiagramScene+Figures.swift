import CoreDiagram
import CoreGeometry

extension DiagramScene {
  /// The cards of the figures with a position, in diagram order: what is known of the figures
  /// before anything else is laid out, since only an unplaced figure waits for the rest.
  static func placedFigureCards(of diagram: Diagram) -> [Rect] {
    diagram.figures.compactMap { figure in
      figure.position.map { position in
        Rect(origin: position.point, size: SceneFigure.cardSize(of: figure))
      }
    }
  }

  /// Every figure of the diagram laid out, in diagram order. A figure with a position sits there,
  /// its card's top-left corner on it. Those with none are parked in a row under everything else
  /// drawn, the placed figures included, as a note pinned to nothing is: `ShapeMetrics.parkingDrop`
  /// below it, from its left edge, `ShapeMetrics.parkingGap` apart, so each lands on nothing drawn
  /// and on no other figure, and nothing else moves for it.
  static func laidFigures(
    of diagram: Diagram,
    under drawn: Rect?,
  ) -> [SceneFigure] {
    var contents = drawn
    for figure in diagram.figures {
      if let position = figure.position {
        let card = Rect(origin: position.point, size: SceneFigure.cardSize(of: figure))
        contents = contents?.union(card) ?? card
      }
    }

    var parkingLeft = contents?.minX ?? 0
    let parkingTop = contents.map { contents in
      contents.maxY + ShapeMetrics.parkingDrop
    } ?? 0
    return diagram.figures.map { figure in
      if let position = figure.position {
        return SceneFigure(laying: figure, at: position.point)
      }

      let origin = Point(x: parkingLeft, y: parkingTop)
      parkingLeft += SceneFigure.cardSize(of: figure).width + ShapeMetrics.parkingGap
      return SceneFigure(laying: figure, at: origin)
    }
  }
}
