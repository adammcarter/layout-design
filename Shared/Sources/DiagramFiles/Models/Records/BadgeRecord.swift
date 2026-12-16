import CoreDiagram

/// A badge as the file spells it.
struct BadgeRecord: Codable {
  private enum CodingKeys: String, CodingKey, CaseIterable {
    case text
    case color
  }

  let badge: DiagramBadge

  init(_ badge: DiagramBadge) {
    self.badge = badge
  }

  init(from decoder: any Decoder) throws {
    try decoder.rejectUnknownFields(besides: CodingKeys.self)
    let container = try decoder.container(keyedBy: CodingKeys.self)

    badge = try DiagramBadge(
      text: container.decodeText(forKey: .text),
      color: container.decode(ColorRecord.self, forKey: .color).color,
    )
  }

  func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encodeText(badge.text, forKey: .text)
    try container.encode(ColorRecord(badge.color), forKey: .color)
  }
}
