import CoreDiagram
import CoreGeometry
import CorePresets
import Foundation

/// Diagrams holding figures, and figure file text, made only through public interfaces.
enum FigureFileSample {
  /// A titled figure placed by a person, and an untitled one waiting for auto-layout.
  static func figures() throws(DiagramError) -> [DiagramFigure] {
    let notation = try FigurePreset.mermaid.notation()
    return try [
      DiagramFigure(
        id: Sample.identifier("flow"),
        title: "Flow",
        notation: notation,
        source: "graph TD\n  a --> b",
        position: DiagramPosition(point: Point(x: 10, y: 20), isPlacedByPerson: true),
        size: Size(width: 320, height: 240),
      ),
      DiagramFigure(
        id: Sample.identifier("mermaid-1"),
        title: "",
        notation: notation,
        source: "sequenceDiagram",
        position: nil,
        size: Size(width: 200.5, height: 100),
      ),
    ]
  }

  /// A diagram holding only the figures.
  static func diagram(figures: [DiagramFigure]) throws(DiagramError) -> Diagram {
    try Diagram(
      title: "Figures",
      direction: .down,
      shapes: [],
      connectors: [],
      notes: [],
      figures: figures,
    )
  }

  /// The rich sample with every kind of figure added.
  static func rich() throws(DiagramError) -> Diagram {
    let rich = try Sample.rich()
    let unusual = try DiagramFigure(
      id: Sample.identifier("quoted"),
      title: "Ünïcode \"quotes\" / slashes",
      notation: FigureNotation(validating: "sketch"),
      source: "line one\n\tline \"two\" / 日本語 \\ end",
      position: DiagramPosition(point: Point(x: 0.1 + 0.2, y: -1.0 / 3), isPlacedByPerson: false),
      size: Size(width: 40, height: 2000),
    )
    return try Diagram(
      title: rich.title,
      direction: rich.direction,
      shapes: rich.shapes,
      connectors: rich.connectors,
      notes: rich.notes,
      figures: figures() + [unusual],
    )
  }

  /// A small valid figure in file text, with extra fields spliced in.
  static func figureText(
    _ extra: String = "",
    id: String = "f",
  ) -> String {
    #"{"id":""# + id + #"","notation":"mermaid","source":"graph TD","#
      + #""size":{"width":100,"height":80}"# + extra + "}"
  }

  /// A whole file in file text with the figures given as its "figures" value, and the shapes.
  static func fileText(
    figures: String,
    shapes: [String] = [],
  ) -> Data {
    Sample.fileText(shapes: shapes, extra: #","figures":"# + figures)
  }
}
