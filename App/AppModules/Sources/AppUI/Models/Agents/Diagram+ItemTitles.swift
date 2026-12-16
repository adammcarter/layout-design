import CoreDiagram

extension Diagram {
  /// The title this diagram holds for the box or group with the id, as an agent's note names
  /// it; nil for an id it does not hold, so a note's own text is never shown.
  func title(ofItemNamed identifier: String) -> String? {
    shapes.first { shape in
      shape.id.rawValue == identifier
    }?.title
  }
}
