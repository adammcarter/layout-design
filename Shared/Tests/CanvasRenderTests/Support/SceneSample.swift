import CoreBehaviour
import CoreDiagram
import CoreGeometry

/// Scenes built directly from their plain values.
enum SceneSample {
  static let red = DiagramColor(red: 1, green: 0, blue: 0, opacity: 1)
  static let blue = DiagramColor(red: 0, green: 0, blue: 1, opacity: 1)
  static let clear = DiagramColor(red: 0, green: 0, blue: 0, opacity: 0)

  static func shape(
    _ id: String = "a",
    form: ShapeForm = .rectangle,
    frame: Rect,
    fill: DiagramColor? = red,
    outline: DiagramStroke = DiagramStroke(color: clear, width: 0, pattern: .solid),
    hasBase: Bool = true,
  ) throws -> SceneShape {
    try SceneShape(
      id: ItemIdentifier(validating: id),
      form: form,
      frame: frame,
      cornerRadius: 0,
      fill: fill,
      outline: outline,
      hasBase: hasBase,
      icon: nil,
      texts: [],
      badge: nil,
    )
  }

  static func line(
    width: Double,
    pattern: LinePattern = .solid,
  ) -> DiagramStroke {
    DiagramStroke(color: red, width: width, pattern: pattern)
  }

  static func note(
    frame: Rect,
    texts: [SceneText] = [],
    pin: ScenePin? = nil,
  ) throws -> SceneNote {
    try SceneNote(
      id: ItemIdentifier(validating: "n"),
      frame: frame,
      texts: texts,
      pin: pin,
    )
  }

  static func connector(
    _ id: String = "c",
    points: [Point],
    line: DiagramStroke,
    endHead: SceneHead? = nil,
    label: SceneLabel? = nil,
    badge: SceneBadge? = nil,
  ) throws -> SceneConnector {
    try SceneConnector(
      id: ItemIdentifier(validating: id),
      points: points,
      line: line,
      startHead: nil,
      endHead: endHead,
      label: label,
      badge: badge,
    )
  }

  /// A scene of the shapes and connectors, its bounds the union of the shapes' frames.
  static func scene(
    _ shapes: [SceneShape],
    connectors: [SceneConnector] = [],
    notes: [SceneNote] = [],
  ) -> DiagramScene {
    var bounds: Rect?
    for shape in shapes {
      bounds = bounds?.union(shape.frame) ?? shape.frame
    }
    return DiagramScene(shapes: shapes, connectors: connectors, notes: notes, bounds: bounds)
  }
}
