import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// A diagram whose texts are edited in place, and the points a double-click lands on.
enum TextSample {
  /// The note's text: two lines.
  static let noteText = "first line\nsecond"

  /// Box `a` titled "Orders" at (100, 100), sized to its text; box `b` 100 by 40 at
  /// (400, 100); box `i` with an icon and a subtitle at (100, 300), sized to its text; the
  /// group `g`, 200 by 120 at (700, 300), holding nothing; `a--b` labelled "calls" and `b--i`
  /// with no label; and `note-1` at (700, 100). Everything is placed by a person.
  static func diagram() throws -> Diagram {
    try Diagram(
      title: "Texts",
      direction: .down,
      shapes: [
        Sample.shape("a", title: "Orders", at: Point(x: 100, y: 100)),
        Sample.box("b", x: 400, y: 100),
        Sample.shape(
          "i",
          title: "Payments",
          subtitle: "Card and bank",
          icon: .hexagon,
          at: Point(x: 100, y: 300),
        ),
        Sample.shape(
          "g",
          form: .frame,
          title: "Group",
          at: Point(x: 700, y: 300),
          size: Size(width: 200, height: 120),
        ),
      ],
      connectors: [
        Sample.connector("a--b", from: "a", to: "b", label: "calls"),
        Sample.connector("b--i", from: "b", to: "i"),
      ],
      notes: [Sample.note("note-1", text: noteText, at: Point(x: 700, y: 100))],
    )
  }

  /// The scene of the diagram.
  static func scene(of diagram: Diagram) -> DiagramScene {
    DragSample.scene(of: diagram)
  }

  /// The middle of the named item: a shape's frame, a note's card or a connector's label.
  static func middle(
    of name: String,
    in scene: DiagramScene,
  ) throws -> Point {
    if let shape = scene.shapes.first(where: { $0.id.rawValue == name }) {
      return shape.frame.center
    }
    if let note = scene.notes.first(where: { $0.id.rawValue == name }) {
      return note.frame.center
    }
    return try #require(scene.connectors.first { $0.id.rawValue == name }?.label).frame.center
  }

  /// The middle of the first stretch of the named connector's line.
  static func onLine(
    of name: String,
    in scene: DiagramScene,
  ) throws -> Point {
    let points = try #require(scene.connectors.first { $0.id.rawValue == name }).points
    return Point(x: (points[0].x + points[1].x) / 2, y: (points[0].y + points[1].y) / 2)
  }

  /// The named shape in the diagram.
  static func shape(
    _ name: String,
    in diagram: Diagram,
  ) throws -> DiagramShape {
    try #require(diagram.shapes.first { $0.id.rawValue == name })
  }

  /// The named connector in the diagram.
  static func connector(
    _ name: String,
    in diagram: Diagram,
  ) throws -> DiagramConnector {
    try #require(diagram.connectors.first { $0.id.rawValue == name })
  }

  /// The named note in the diagram.
  static func note(
    _ name: String,
    in diagram: Diagram,
  ) throws -> DiagramNote {
    try #require(diagram.notes.first { $0.id.rawValue == name })
  }
}
