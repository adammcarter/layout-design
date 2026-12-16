import CoreDiagram
import CoreGeometry
import CoreLayout

extension DiagramScene {
  /// Every connector of the diagram laid out, in diagram order, each with the spot its
  /// label is centred on. The connectors are routed together (`Routing`), between the
  /// frames of every shape; a connector that names a shape the diagram does not have is
  /// left out.
  static func connectors(
    of diagram: Diagram,
    in layout: ShapeFrames,
    measurer: some TextMeasuring,
  ) -> [(connector: SceneConnector, labelPoint: Point)] {
    let places = Dictionary(
      zip(diagram.shapes.map(\.id), diagram.shapes.indices),
      uniquingKeysWith: { first, _ in first },
    )
    let outlines = diagram.shapes.map { shape in
      ShapeOutline(form: shape.form, frame: layout.frame(of: shape))
    }
    let joined = diagram.connectors.compactMap { connector in
      link(of: connector, between: places, measurer: measurer).map { link in
        (connector: connector, link: link)
      }
    }
    let boxes = zip(outlines, diagram.shapes).map { outline, shape in
      RoutingBox(
        frame: outline.frame,
        isOpen: outline.form == .frame,
        container: shape.container.flatMap { places[$0] },
      )
    }
    let routing = Routing(of: boxes, joinedBy: joined.map(\.link))

    return zip(joined, routing.routes).map { joined, route in
      (
        connector: SceneConnector(
          laying: joined.connector,
          along: route,
          from: outlines[joined.link.from],
          to: outlines[joined.link.to],
          measurer: measurer,
        ),
        labelPoint: route.labelPoint,
      )
    }
  }

  /// The connector as a link between its two shapes' places in the diagram, with the room
  /// its label takes; none when it names a shape the diagram does not have.
  private static func link(
    of connector: DiagramConnector,
    between places: [ItemIdentifier: Int],
    measurer: some TextMeasuring,
  ) -> RoutingLink? {
    guard let from = places[connector.from], let to = places[connector.to] else {
      return nil
    }

    return RoutingLink(
      from: from,
      to: to,
      label: SceneConnector.labelSize(of: connector, measurer: measurer),
    )
  }
}
