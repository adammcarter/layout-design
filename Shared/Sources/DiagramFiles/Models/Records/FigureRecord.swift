import CoreDiagram

/// A figure as the file spells it. An empty title and no position are left out.
struct FigureRecord: Codable {
  private enum CodingKeys: String, CodingKey, CaseIterable {
    case id
    case title
    case notation
    case source
    case position
    case size
  }

  let figure: DiagramFigure

  init(_ figure: DiagramFigure) {
    self.figure = figure
  }

  init(from decoder: any Decoder) throws {
    try decoder.rejectUnknownFields(besides: CodingKeys.self)
    let values = try decoder.container(keyedBy: CodingKeys.self)

    figure = try DiagramFigure(
      id: values.decodeIdentifier(forKey: .id),
      title: values.decodeText(forKey: .title),
      notation: values.decodeNotation(forKey: .notation),
      source: values.decode(String.self, forKey: .source),
      position: values.decodeIfPresent(PositionRecord.self, forKey: .position)?.position,
      size: values.decode(SizeRecord.self, forKey: .size).size,
    )
  }

  func encode(to encoder: any Encoder) throws {
    var values = encoder.container(keyedBy: CodingKeys.self)
    try values.encode(figure.id.rawValue, forKey: .id)
    try values.encodeText(figure.title, forKey: .title)
    try values.encode(figure.notation.rawValue, forKey: .notation)
    try values.encode(figure.source, forKey: .source)
    try values.encodeIfPresent(figure.position.map(PositionRecord.init), forKey: .position)
    try values.encode(SizeRecord(figure.size), forKey: .size)
  }
}
