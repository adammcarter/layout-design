import CoreDiagram
import CoreGeometry

/// Builders for figures, and the edit sample with two figures added.
///
/// `EditSample.diagram()` with the figures `figure-1` (titled "Flow", no place) and
/// `figure-2` (untitled, placed by a person), in that order.
enum FigureSample {
  static let size = Size(width: 320, height: 240)

  static func notation(_ text: String = "sketch") throws(DiagramError) -> FigureNotation {
    try FigureNotation(validating: text)
  }

  static func figure(
    _ id: String,
    title: String = "",
    source: String = "a -> b",
    position: DiagramPosition? = nil,
    size: Size = size,
  ) throws(DiagramError) -> DiagramFigure {
    try DiagramFigure(
      id: Sample.identifier(id),
      title: title,
      notation: notation(),
      source: source,
      position: position,
      size: size,
    )
  }

  static func figures() throws(DiagramError) -> [DiagramFigure] {
    try [
      figure("figure-1", title: "Flow"),
      figure("figure-2", position: EditSample.position(x: 500, y: 40)),
    ]
  }

  /// The edit sample's items with the given figures.
  static func diagram(figures: [DiagramFigure]) throws(DiagramError) -> Diagram {
    try Diagram(
      title: "Shop",
      direction: .down,
      shapes: EditSample.shapes(),
      connectors: EditSample.connectors(),
      notes: EditSample.notes(),
      figures: figures,
    )
  }

  /// The edit sample with `figures()`.
  static func diagram() throws(DiagramError) -> Diagram {
    try diagram(figures: figures())
  }
}
