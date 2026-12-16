import CoreDiagram
import CoreGeometry

/// A small diagram to edit, and builders for the values edits carry.
///
/// The frame `system` holds `web` and `api`; `db` stands alone. The connectors are
/// `web--api` and `api--db`. The notes are `note-1` pinned to `web`, `note-2` pinned to
/// `api--db`, and `note-3` pinned to nothing.
enum EditSample {
  static func shapes() throws(DiagramError) -> [DiagramShape] {
    try [
      Sample.shape("system", form: .frame),
      Sample.shape("web", container: "system"),
      Sample.shape("api", container: "system"),
      Sample.shape("db", form: .ellipse),
    ]
  }

  static func connectors() throws(DiagramError) -> [DiagramConnector] {
    try [
      Sample.connector("web--api", from: "web", to: "api"),
      Sample.connector("api--db", from: "api", to: "db"),
    ]
  }

  static func notes() throws(DiagramError) -> [DiagramNote] {
    try [
      Sample.note("note-1", pinnedTo: "web"),
      Sample.note("note-2", pinnedTo: "api--db"),
      Sample.note("note-3"),
    ]
  }

  /// The sample diagram, with any part given here in place of the sample's own.
  static func diagram(
    title: String = "Shop",
    direction: FlowDirection = .down,
    shapes: [DiagramShape]? = nil,
    connectors: [DiagramConnector]? = nil,
    notes: [DiagramNote]? = nil,
  ) throws -> Diagram {
    try Diagram(
      title: title,
      direction: direction,
      shapes: shapes ?? Self.shapes(),
      connectors: connectors ?? Self.connectors(),
      notes: notes ?? Self.notes(),
    )
  }

  static func position(
    x: Double,
    y: Double,
    isPlacedByPerson: Bool = true,
  ) -> DiagramPosition {
    DiagramPosition(
      point: Point(
        x: x,
        y: y,
      ),
      isPlacedByPerson: isPlacedByPerson,
    )
  }

  static func shape(
    _ id: String,
    form: ShapeForm = .rectangle,
    title: String = "Title",
    container: String? = nil,
    position: DiagramPosition? = nil,
    size: Size? = nil,
  ) throws(DiagramError) -> DiagramShape {
    var shape = try Sample.shape(
      id,
      form: form,
      title: title,
      container: container,
    )
    shape.position = position
    shape.size = size
    return shape
  }

  static func replacing(
    _ shapes: [DiagramShape],
    at index: Int,
    with shape: DiagramShape,
  ) -> [DiagramShape] {
    var result = shapes
    result[index] = shape
    return result
  }
}
