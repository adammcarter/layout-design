import CoreDiagram
import CorePresets

/// Small builders for sample items and diagrams, made only through public interfaces.
enum Sample {
  static func identifier(_ text: String) throws(DiagramError) -> ItemIdentifier {
    try ItemIdentifier(validating: text)
  }

  static func shape(
    _ preset: ShapePreset,
    id: String = "a",
    container: String? = nil,
  ) throws(DiagramError) -> DiagramShape {
    try preset.makeShape(
      id: identifier(id),
      title: "Title",
      subtitle: "Subtitle",
      detail: "Detail",
      container: container.map(identifier),
    )
  }

  static func connector(_ preset: ConnectorPreset) throws(DiagramError) -> DiagramConnector {
    try preset.makeConnector(
      id: identifier("a--b"),
      from: identifier("a"),
      to: identifier("b"),
      label: "Label",
      subtitle: "Subtitle",
    )
  }

  /// A diagram holding the shape, and a child shape inside it when it is a frame.
  static func diagram(holding shape: DiagramShape) throws(DiagramError) -> Diagram {
    var shapes = [shape]
    if shape.form == .frame {
      try shapes.append(Sample.shape(.service, id: "child", container: shape.id.rawValue))
    }

    return try Diagram(
      title: "Sample",
      direction: .down,
      shapes: shapes,
      connectors: [],
      notes: [],
    )
  }

  /// A diagram of two shapes joined by the connector.
  static func diagram(holding connector: DiagramConnector) throws(DiagramError) -> Diagram {
    try Diagram(
      title: "Sample",
      direction: .right,
      shapes: [
        Sample.shape(.service, id: "a"),
        Sample.shape(.datastore, id: "b"),
      ],
      connectors: [connector],
      notes: [],
    )
  }
}
