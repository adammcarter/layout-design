import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Diagrams to draw arrows in from a box's dot, the template the arrows are made from, and
/// where a dot sits, worked out by hand.
enum LinkSample {
  /// How far the dot's centre stands out from its side, in slops: 18 points on screen.
  static let dotDistance = 6.0

  /// Box `a` over `ResizeSample.frame`, `b` 100 by 40 at (500, 130) and `c` 100 by 40 at
  /// (100, 400), all placed by a person, flowing the given way, with the connectors and notes.
  static func boxes(
    _ direction: FlowDirection = .right,
    connectors: [DiagramConnector] = [],
    notes: [DiagramNote] = [],
  ) throws -> Diagram {
    let frame = ResizeSample.frame
    return try Diagram(
      title: "Linked",
      direction: direction,
      shapes: [
        Sample.shape("a", at: frame.origin, size: frame.size),
        Sample.box("b", x: 500, y: 130),
        Sample.box("c", x: 100, y: 400),
      ],
      connectors: connectors,
      notes: notes,
    )
  }

  /// A box `a` 600 by 400 at (100, 100), roomy enough for its dot at 10% zoom, and `b` far to
  /// its right, flowing right.
  static func roomy() throws -> Diagram {
    try Diagram(
      title: "Roomy",
      direction: .right,
      shapes: [
        Sample.shape("a", at: Point(x: 100, y: 100), size: Size(width: 600, height: 400)),
        Sample.box("b", x: 1200, y: 280),
      ],
      connectors: [],
      notes: [],
    )
  }

  /// A connector unlike any default: every field but its id and ends set to something.
  static func template() throws -> DiagramConnector {
    try DiagramConnector(
      id: Sample.identifier("template"),
      from: Sample.identifier("template"),
      to: Sample.identifier("template"),
      label: "via",
      subtitle: "under",
      line: DiagramStroke(color: Sample.fill, width: 3, pattern: .dashed),
      startHead: .open,
      endHead: .filled,
      badge: Sample.badge,
      isCrossedOut: true,
      presetName: PresetName(validating: "kept"),
    )
  }

  /// The template with the id and ends.
  static func made(
    _ id: String,
    from: String,
    to: String,
  ) throws -> DiagramConnector {
    var connector = try template()
    connector.id = try Sample.identifier(id)
    connector.from = try Sample.identifier(from)
    connector.to = try Sample.identifier(to)
    return connector
  }

  /// A session that makes arrows from the template.
  static func session() throws -> CanvasSession {
    var session = CanvasSession()
    session.linkTemplate = try template()
    return session
  }

  /// The centre of the scene's dot at the slop.
  static func dotCentre(
    in scene: DiagramScene,
    slop: Double,
  ) throws -> Point {
    try #require(scene.linkDot).centre(outBy: dotDistance * slop)
  }
}
