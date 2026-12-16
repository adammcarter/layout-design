import CoreDiagram

/// A shape as the file spells it. Empty text, absent values and a false crossed-out flag
/// are left out.
struct ShapeRecord: Codable {
  private enum CodingKeys: String, CodingKey, CaseIterable {
    case id
    case title
    case subtitle
    case detail
    case form
    case cornerRadius
    case icon
    case fill
    case outline
    case badge
    case crossedOut
    case container
    case position
    case size
    case presetName
  }

  let shape: DiagramShape

  init(_ shape: DiagramShape) {
    self.shape = shape
  }

  init(from decoder: any Decoder) throws {
    try decoder.rejectUnknownFields(besides: CodingKeys.self)
    let values = try decoder.container(keyedBy: CodingKeys.self)

    shape = try DiagramShape(
      id: values.decodeIdentifier(forKey: .id),
      form: values.decodeWord(forKey: .form, reading: ShapeForm.init(fileWord:)),
      title: values.decodeText(forKey: .title),
      subtitle: values.decodeText(forKey: .subtitle),
      detail: values.decodeText(forKey: .detail),
      icon: values.decodeWordIfPresent(forKey: .icon, reading: DiagramIcon.init(fileWord:)),
      fill: values.decodeIfPresent(ColorRecord.self, forKey: .fill)?.color,
      outline: values.decode(StrokeRecord.self, forKey: .outline).stroke,
      cornerRadius: values.decode(Double.self, forKey: .cornerRadius),
      badge: values.decodeIfPresent(BadgeRecord.self, forKey: .badge)?.badge,
      isCrossedOut: values.decodeIfPresent(Bool.self, forKey: .crossedOut) ?? false,
      container: values.decodeIdentifierIfPresent(forKey: .container),
      position: values.decodeIfPresent(PositionRecord.self, forKey: .position)?.position,
      size: values.decodeIfPresent(SizeRecord.self, forKey: .size)?.size,
      presetName: values.decodePresetNameIfPresent(forKey: .presetName),
    )
  }

  func encode(to encoder: any Encoder) throws {
    var values = encoder.container(keyedBy: CodingKeys.self)
    try values.encode(shape.id.rawValue, forKey: .id)
    try values.encodeText(shape.title, forKey: .title)
    try values.encodeText(shape.subtitle, forKey: .subtitle)
    try values.encodeText(shape.detail, forKey: .detail)
    try values.encode(shape.form.fileWord, forKey: .form)
    try values.encode(shape.cornerRadius, forKey: .cornerRadius)
    try values.encodeIfPresent(shape.icon?.fileWord, forKey: .icon)
    try values.encodeIfPresent(shape.fill.map(ColorRecord.init), forKey: .fill)
    try values.encode(StrokeRecord(shape.outline), forKey: .outline)
    try values.encodeIfPresent(shape.badge.map(BadgeRecord.init), forKey: .badge)
    try values.encodeFlag(shape.isCrossedOut, forKey: .crossedOut)
    try values.encodeIfPresent(shape.container?.rawValue, forKey: .container)
    try values.encodeIfPresent(shape.position.map(PositionRecord.init), forKey: .position)
    try values.encodeIfPresent(shape.size.map(SizeRecord.init), forKey: .size)
    try values.encodeIfPresent(shape.presetName?.rawValue, forKey: .presetName)
  }
}
