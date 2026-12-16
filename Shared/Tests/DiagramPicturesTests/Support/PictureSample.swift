import CoreDiagram
import CoreGeometry
import DiagramFiles
import Foundation

/// Sample diagrams and diagram files, made only through public interfaces.
enum PictureSample {
  static let ink = DiagramColor(
    red: 0.2,
    green: 0.4,
    blue: 0.6,
    opacity: 1,
  )

  static let empty = Diagram(
    title: "Empty",
    direction: .down,
  )

  /// A diagram of so many boxes, each placed by a person in rows of twenty, 200 points apart.
  static func boxes(_ count: Int) throws(DiagramError) -> Diagram {
    var shapes: [DiagramShape] = []
    for index in 0 ..< count {
      let point = Point(x: Double(index % 20) * 200, y: Double(index / 20) * 200)
      try shapes.append(DiagramShape(
        id: ItemIdentifier(validating: "box-\(index)"),
        form: .rectangle,
        title: "Box \(index)",
        subtitle: "",
        detail: "",
        icon: nil,
        fill: ink,
        outline: DiagramStroke(color: ink, width: 1.5, pattern: .solid),
        cornerRadius: 8,
        container: nil,
        position: DiagramPosition(point: point, isPlacedByPerson: true),
        size: nil,
        presetName: nil,
      ))
    }
    return try Diagram(
      title: "Boxes",
      direction: .down,
      shapes: shapes,
      connectors: [],
      notes: [],
    )
  }

  /// One box and one Mermaid block.
  static func withMermaid() throws(DiagramError) -> Diagram {
    let boxes = try boxes(1)
    return try Diagram(
      title: "Mermaid",
      direction: .down,
      shapes: boxes.shapes,
      connectors: [],
      notes: [],
      figures: [
        DiagramFigure(
          id: ItemIdentifier(validating: "calls"),
          title: "Calls",
          notation: FigureNotation(validating: "mermaid"),
          source: "sequenceDiagram\n  a ->> b: hi",
          position: DiagramPosition(point: Point(x: 0, y: 300), isPlacedByPerson: true),
          size: Size(width: 320, height: 240),
        ),
      ],
    )
  }

  /// A file in a fresh temporary folder holding the bytes.
  static func file(holding data: Data) throws -> URL {
    let folder = FileManager.default.temporaryDirectory
      .appending(path: "DiagramPicturesTests-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let url = folder.appending(path: "sample.diagram")
    try data.write(to: url)
    return url
  }

  /// A file in a fresh temporary folder holding the diagram as the app saves it.
  static func file(of diagram: Diagram) throws -> URL {
    try file(holding: DiagramFile.encode(diagram))
  }
}
