import CoreDiagram

/// A connector as the file spells it. Empty text, absent values and a false crossed-out
/// flag are left out.
struct ConnectorRecord: Codable {
  private enum CodingKeys: String, CodingKey, CaseIterable {
    case id
    case from
    case to
    case label
    case subtitle
    case line
    case startHead
    case endHead
    case badge
    case crossedOut
    case presetName
  }

  let connector: DiagramConnector

  init(_ connector: DiagramConnector) {
    self.connector = connector
  }

  init(from decoder: any Decoder) throws {
    try decoder.rejectUnknownFields(besides: CodingKeys.self)
    let values = try decoder.container(keyedBy: CodingKeys.self)

    connector = try DiagramConnector(
      id: values.decodeIdentifier(forKey: .id),
      from: values.decodeIdentifier(forKey: .from),
      to: values.decodeIdentifier(forKey: .to),
      label: values.decodeText(forKey: .label),
      subtitle: values.decodeText(forKey: .subtitle),
      line: values.decode(StrokeRecord.self, forKey: .line).stroke,
      startHead: values.decodeWordIfPresent(
        forKey: .startHead,
        reading: ConnectorHead.init(fileWord:),
      ),
      endHead: values.decodeWordIfPresent(
        forKey: .endHead,
        reading: ConnectorHead.init(fileWord:),
      ),
      badge: values.decodeIfPresent(BadgeRecord.self, forKey: .badge)?.badge,
      isCrossedOut: values.decodeIfPresent(Bool.self, forKey: .crossedOut) ?? false,
      presetName: values.decodePresetNameIfPresent(forKey: .presetName),
    )
  }

  func encode(to encoder: any Encoder) throws {
    var values = encoder.container(keyedBy: CodingKeys.self)
    try values.encode(connector.id.rawValue, forKey: .id)
    try values.encode(connector.from.rawValue, forKey: .from)
    try values.encode(connector.to.rawValue, forKey: .to)
    try values.encodeText(connector.label, forKey: .label)
    try values.encodeText(connector.subtitle, forKey: .subtitle)
    try values.encode(StrokeRecord(connector.line), forKey: .line)
    try values.encodeIfPresent(connector.startHead?.fileWord, forKey: .startHead)
    try values.encodeIfPresent(connector.endHead?.fileWord, forKey: .endHead)
    try values.encodeIfPresent(connector.badge.map(BadgeRecord.init), forKey: .badge)
    try values.encodeFlag(connector.isCrossedOut, forKey: .crossedOut)
    try values.encodeIfPresent(connector.presetName?.rawValue, forKey: .presetName)
  }
}
