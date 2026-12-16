import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Sample shapes and scenes, made only through public interfaces.
enum Sample {
  static let fill = DiagramColor(
    red: 0.1,
    green: 0.2,
    blue: 0.3,
    opacity: 0.12,
  )

  static let outline = DiagramStroke(
    color: DiagramColor(red: 0.4, green: 0.5, blue: 0.6, opacity: 0.22),
    width: 1,
    pattern: .solid,
  )

  static let line = DiagramStroke(
    color: DiagramColor(red: 0, green: 0, blue: 0, opacity: 0.37),
    width: 1.25,
    pattern: .solid,
  )

  static let badge = DiagramBadge(
    text: "NEW",
    color: DiagramColor(red: 1, green: 0.2, blue: 0.2, opacity: 1),
  )

  static func identifier(_ text: String) throws(DiagramError) -> ItemIdentifier {
    try ItemIdentifier(validating: text)
  }

  static func shape(
    _ id: String,
    form: ShapeForm = .rectangle,
    title: String = "abc",
    subtitle: String = "",
    icon: DiagramIcon? = nil,
    at point: Point? = nil,
    size: Size? = nil,
    container: String? = nil,
  ) throws -> DiagramShape {
    try DiagramShape(
      id: identifier(id),
      form: form,
      title: title,
      subtitle: subtitle,
      detail: "Not drawn yet",
      icon: icon,
      fill: fill,
      outline: outline,
      cornerRadius: 12,
      badge: nil,
      isCrossedOut: false,
      container: container.map { text in
        try ItemIdentifier(validating: text)
      },
      position: point.map { point in
        DiagramPosition(point: point, isPlacedByPerson: true)
      },
      size: size,
      presetName: nil,
    )
  }

  /// A shape 100 wide and 40 high.
  static func box(
    _ id: String,
    x: Double,
    y: Double = 0,
    form: ShapeForm = .rectangle,
  ) throws -> DiagramShape {
    try shape(
      id,
      form: form,
      at: Point(x: x, y: y),
      size: Size(width: 100, height: 40),
    )
  }

  static func connector(
    _ id: String,
    from: String,
    to: String,
    label: String = "",
    subtitle: String = "",
    startHead: ConnectorHead? = nil,
    endHead: ConnectorHead? = nil,
  ) throws -> DiagramConnector {
    try DiagramConnector(
      id: identifier(id),
      from: identifier(from),
      to: identifier(to),
      label: label,
      subtitle: subtitle,
      line: line,
      startHead: startHead,
      endHead: endHead,
      badge: nil,
      isCrossedOut: false,
      presetName: nil,
    )
  }

  static func note(
    _ id: String,
    text: String = "abc",
    pinnedTo item: String? = nil,
    at point: Point? = nil,
  ) throws -> DiagramNote {
    try DiagramNote(
      id: identifier(id),
      text: text,
      pinnedTo: item.map { text in
        try ItemIdentifier(validating: text)
      },
      position: point.map { point in
        DiagramPosition(point: point, isPlacedByPerson: true)
      },
    )
  }

  /// The one scene note made from the one note, beside a box `a` at (100, 100).
  static func sceneNote(_ note: DiagramNote) throws -> SceneNote {
    try #require(
      scene([box("a", x: 100, y: 100)], connectors: [], notes: [note]).notes.first,
    )
  }

  static func scene(
    _ shapes: [DiagramShape],
    connectors: [DiagramConnector],
    notes: [DiagramNote] = [],
    direction: FlowDirection = .down,
  ) throws -> DiagramScene {
    try DiagramScene(
      diagram: Diagram(
        title: "Sample",
        direction: direction,
        shapes: shapes,
        connectors: connectors,
        notes: notes,
      ),
      measurer: FixedWidthMeasurer(),
    )
  }

  /// The one scene connector made from the one connector, between two boxes 200 apart:
  /// `a` on the left and `b`, in the given form, on the right.
  static func sceneConnector(
    _ connector: DiagramConnector,
    endForm: ShapeForm = .rectangle,
  ) throws -> SceneConnector {
    let shapes = try [box("a", x: 0), box("b", x: 300, form: endForm)]

    return try #require(scene(shapes, connectors: [connector]).connectors.first)
  }

  static func scene(_ shapes: [DiagramShape]) throws -> DiagramScene {
    try DiagramScene(
      diagram: Diagram(
        title: "Sample",
        direction: .down,
        shapes: shapes,
        connectors: [],
        notes: [],
      ),
      measurer: FixedWidthMeasurer(),
    )
  }

  /// The one scene shape made from the one shape.
  static func sceneShape(_ shape: DiagramShape) throws -> SceneShape {
    try #require(scene([shape]).shapes.first)
  }

  static func frames(in scene: DiagramScene) -> [String: Rect] {
    Dictionary(
      uniqueKeysWithValues: scene.shapes.map { shape in
        (shape.id.rawValue, shape.frame)
      },
    )
  }

  static func text(count: Int) -> String {
    String(repeating: "a", count: count)
  }
}
