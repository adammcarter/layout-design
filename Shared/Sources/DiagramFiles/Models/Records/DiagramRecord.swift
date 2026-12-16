import CoreDiagram

/// The whole file: the format number, then the diagram. The format, title, direction, shapes,
/// connectors and notes are always written, the lists even when empty; the figures only when
/// there are any, so a file without figures reads and writes as one from before figures.
struct DiagramRecord: Codable {
  private enum CodingKeys: String, CodingKey, CaseIterable {
    case format
    case title
    case direction
    case shapes
    case connectors
    case notes
    case figures
  }

  let title: String
  let direction: FlowDirection
  let shapes: [ShapeRecord]
  let connectors: [ConnectorRecord]
  let notes: [NoteRecord]
  let figures: [FigureRecord]

  init(_ diagram: Diagram) {
    title = diagram.title
    direction = diagram.direction
    shapes = diagram.shapes.map(ShapeRecord.init)
    connectors = diagram.connectors.map(ConnectorRecord.init)
    notes = diagram.notes.map(NoteRecord.init)
    figures = diagram.figures.map(FigureRecord.init)
  }

  init(from decoder: any Decoder) throws {
    try decoder.rejectUnknownFields(besides: CodingKeys.self)
    let values = try decoder.container(keyedBy: CodingKeys.self)

    title = try values.decodeText(forKey: .title)
    direction = try values.decodeWord(forKey: .direction, reading: FlowDirection.init(fileWord:))
    shapes = try values.decode([ShapeRecord].self, forKey: .shapes)
    connectors = try values.decode([ConnectorRecord].self, forKey: .connectors)
    notes = try values.decode([NoteRecord].self, forKey: .notes)
    figures = try values.decodeIfPresent([FigureRecord].self, forKey: .figures) ?? []
  }

  func encode(to encoder: any Encoder) throws {
    var values = encoder.container(keyedBy: CodingKeys.self)
    try values.encode(DiagramFile.formatVersion, forKey: .format)
    try values.encode(title, forKey: .title)
    try values.encode(direction.fileWord, forKey: .direction)
    try values.encode(shapes, forKey: .shapes)
    try values.encode(connectors, forKey: .connectors)
    try values.encode(notes, forKey: .notes)
    if !figures.isEmpty {
      try values.encode(figures, forKey: .figures)
    }
  }

  /// The diagram the record holds, checked against every rule.
  func makeDiagram() throws(DiagramError) -> Diagram {
    try Diagram(
      title: title,
      direction: direction,
      shapes: shapes.map(\.shape),
      connectors: connectors.map(\.connector),
      notes: notes.map(\.note),
      figures: figures.map(\.figure),
    )
  }
}
