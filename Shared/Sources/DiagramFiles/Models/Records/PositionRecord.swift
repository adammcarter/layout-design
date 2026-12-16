import CoreDiagram
import CoreGeometry

/// A position as the file spells it; whether a person placed it is always written.
struct PositionRecord: Codable {
  private enum CodingKeys: String, CodingKey, CaseIterable {
    case x
    case y
    case placedByPerson
  }

  let position: DiagramPosition

  init(_ position: DiagramPosition) {
    self.position = position
  }

  init(from decoder: any Decoder) throws {
    try decoder.rejectUnknownFields(besides: CodingKeys.self)
    let container = try decoder.container(keyedBy: CodingKeys.self)

    position = try DiagramPosition(
      point: Point(
        x: container.decode(Double.self, forKey: .x),
        y: container.decode(Double.self, forKey: .y),
      ),
      isPlacedByPerson: container.decode(Bool.self, forKey: .placedByPerson),
    )
  }

  func encode(to encoder: any Encoder) throws {
    var container = encoder.container(keyedBy: CodingKeys.self)
    try container.encode(position.point.x, forKey: .x)
    try container.encode(position.point.y, forKey: .y)
    try container.encode(position.isPlacedByPerson, forKey: .placedByPerson)
  }
}
