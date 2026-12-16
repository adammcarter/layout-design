import CoreDiagram

/// A note as the file spells it. Empty text and absent values are left out.
struct NoteRecord: Codable {
  private enum CodingKeys: String, CodingKey, CaseIterable {
    case id
    case text
    case pinnedTo
    case position
  }

  let note: DiagramNote

  init(_ note: DiagramNote) {
    self.note = note
  }

  init(from decoder: any Decoder) throws {
    try decoder.rejectUnknownFields(besides: CodingKeys.self)
    let values = try decoder.container(keyedBy: CodingKeys.self)

    note = try DiagramNote(
      id: values.decodeIdentifier(forKey: .id),
      text: values.decodeText(forKey: .text),
      pinnedTo: values.decodeIdentifierIfPresent(forKey: .pinnedTo),
      position: values.decodeIfPresent(PositionRecord.self, forKey: .position)?.position,
    )
  }

  func encode(to encoder: any Encoder) throws {
    var values = encoder.container(keyedBy: CodingKeys.self)
    try values.encode(note.id.rawValue, forKey: .id)
    try values.encodeText(note.text, forKey: .text)
    try values.encodeIfPresent(note.pinnedTo?.rawValue, forKey: .pinnedTo)
    try values.encodeIfPresent(note.position.map(PositionRecord.init), forKey: .position)
  }
}
