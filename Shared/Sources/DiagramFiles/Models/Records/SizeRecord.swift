import CoreGeometry

/// A shape's size as the file spells it.
struct SizeRecord: Codable {
  private enum CodingKeys: String, CodingKey, CaseIterable {
    case width
    case height
  }

  let size: Size

  init(_ size: Size) {
    self.size = size
  }

  init(from decoder: any Decoder) throws {
    try decoder.rejectUnknownFields(besides: CodingKeys.self)
    let container = try decoder.container(keyedBy: CodingKeys.self)

    size = try Size(
      width: container.decode(Double.self, forKey: .width),
      height: container.decode(Double.self, forKey: .height),
    )
  }

  func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(size.width, forKey: .width)
    try container.encode(size.height, forKey: .height)
  }
}
