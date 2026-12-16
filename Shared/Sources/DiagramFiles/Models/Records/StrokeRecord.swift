import CoreDiagram

/// A stroke as the file spells it.
struct StrokeRecord: Codable {
  private enum CodingKeys: String, CodingKey, CaseIterable {
    case color
    case width
    case pattern
  }

  let stroke: DiagramStroke

  init(_ stroke: DiagramStroke) {
    self.stroke = stroke
  }

  init(from decoder: any Decoder) throws {
    try decoder.rejectUnknownFields(besides: CodingKeys.self)
    let container = try decoder.container(keyedBy: CodingKeys.self)

    stroke = try DiagramStroke(
      color: container.decodeIfPresent(ColorRecord.self, forKey: .color)?.color,
      width: container.decode(Double.self, forKey: .width),
      pattern: container.decodeWord(forKey: .pattern, reading: LinePattern.init(fileWord:)),
    )
  }

  func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encodeIfPresent(stroke.color.map(ColorRecord.init), forKey: .color)
    try container.encode(stroke.width, forKey: .width)
    try container.encode(stroke.pattern.fileWord, forKey: .pattern)
  }
}
