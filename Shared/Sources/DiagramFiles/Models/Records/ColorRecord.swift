import CoreDiagram

/// A colour as the file spells it: four exact numbers.
struct ColorRecord: Codable {
  private enum CodingKeys: String, CodingKey, CaseIterable {
    case red
    case green
    case blue
    case opacity
  }

  let color: DiagramColor

  init(_ color: DiagramColor) {
    self.color = color
  }

  init(from decoder: any Decoder) throws {
    try decoder.rejectUnknownFields(besides: CodingKeys.self)
    let container = try decoder.container(keyedBy: CodingKeys.self)

    color = try DiagramColor(
      red: container.decode(Double.self, forKey: .red),
      green: container.decode(Double.self, forKey: .green),
      blue: container.decode(Double.self, forKey: .blue),
      opacity: container.decode(Double.self, forKey: .opacity),
    )
  }

  func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(color.red, forKey: .red)
    try container.encode(color.green, forKey: .green)
    try container.encode(color.blue, forKey: .blue)
    try container.encode(color.opacity, forKey: .opacity)
  }
}
