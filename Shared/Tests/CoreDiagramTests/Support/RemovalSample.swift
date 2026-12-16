import CoreDiagram
import CoreGeometry

/// A diagram to remove things from, each list in an order a removal cuts into the middle of.
///
/// The frame `outer` holds the frame `system`, which holds `web` and `api`; `db` and
/// `cache` stand alone. The connectors are `web--api`, `web--db`, `api--db` and
/// `cache--db`. The notes are `note-1` on `web`, `note-4` on `api`, `note-2` on
/// `api--db`, `note-3` on nothing and `note-5` on `web--api`. Some have a place or a size.
enum RemovalSample {
  static func diagram() throws -> Diagram {
    var lone = try Sample.note("note-3")
    lone.position = EditSample.position(x: -20, y: 5, isPlacedByPerson: false)
    var onArrow = try Sample.note("note-5", pinnedTo: "web--api")
    onArrow.position = EditSample.position(x: 60, y: 70)
    return try Diagram(
      title: "Removals",
      direction: .right,
      shapes: [
        EditSample.shape("outer", form: .frame, title: "Outer"),
        EditSample.shape("system", form: .frame, title: "System", container: "outer"),
        EditSample.shape("web", title: "Web", container: "system"),
        EditSample.shape(
          "api",
          title: "API",
          container: "system",
          position: EditSample.position(x: 120, y: 40),
          size: Size(width: 110, height: 60),
        ),
        EditSample.shape(
          "db",
          form: .ellipse,
          title: "DB",
          position: EditSample.position(x: 300, y: 40),
        ),
        EditSample.shape("cache", title: "Cache"),
      ],
      connectors: [
        Sample.connector("web--api", from: "web", to: "api"),
        Sample.connector("web--db", from: "web", to: "db"),
        Sample.connector("api--db", from: "api", to: "db"),
        Sample.connector("cache--db", from: "cache", to: "db"),
      ],
      notes: [
        Sample.note("note-1", pinnedTo: "web"),
        Sample.note("note-4", pinnedTo: "api"),
        Sample.note("note-2", pinnedTo: "api--db"),
        lone,
        onArrow,
      ],
    )
  }
}
