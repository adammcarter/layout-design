import CoreDiagram
import Testing

/// A removal takes with it what cannot stand without the removed item, and nothing more.
struct DiagramApplyingRemovalTests {
  @Test
  func `removing a shape removes its connectors and the notes pinned to any of them`() throws {
    let diagram = try EditSample.diagram()

    let edited = try diagram.applying([.remove(Sample.identifier("api"))])

    let expected = try EditSample.diagram(
      shapes: [
        Sample.shape("system", form: .frame),
        Sample.shape("web", container: "system"),
        Sample.shape("db", form: .ellipse),
      ],
      connectors: [],
      notes: [Sample.note("note-1", pinnedTo: "web"), Sample.note("note-3")],
    )
    #expect(edited == expected)
  }

  @Test
  func `removing a shape removes the notes pinned to it`() throws {
    let diagram = try EditSample.diagram()

    let edited = try diagram.applying([.remove(Sample.identifier("web"))])

    let expected = try EditSample.diagram(
      shapes: [
        Sample.shape("system", form: .frame),
        Sample.shape("api", container: "system"),
        Sample.shape("db", form: .ellipse),
      ],
      connectors: [Sample.connector("api--db", from: "api", to: "db")],
      notes: [Sample.note("note-2", pinnedTo: "api--db"), Sample.note("note-3")],
    )
    #expect(edited == expected)
  }

  @Test
  func `removing a connector removes only it and the notes pinned to it`() throws {
    let diagram = try EditSample.diagram()

    let edited = try diagram.applying([.remove(Sample.identifier("api--db"))])

    let expected = try EditSample.diagram(
      connectors: [Sample.connector("web--api", from: "web", to: "api")],
      notes: [Sample.note("note-1", pinnedTo: "web"), Sample.note("note-3")],
    )
    #expect(edited == expected)
  }

  @Test(arguments: ["note-1", "note-2", "note-3"])
  func `removing a note removes only that note`(name: String) throws {
    let diagram = try EditSample.diagram()

    let edited = try diagram.applying([.remove(Sample.identifier(name))])

    let notes = try EditSample.notes().filter { $0.id.rawValue != name }
    #expect(try edited == EditSample.diagram(notes: notes))
  }

  @Test
  func `removing a frame with no container sets the shapes inside it free`() throws {
    let diagram = try EditSample.diagram()

    let edited = try diagram.applying([.remove(Sample.identifier("system"))])

    let shapes = try [
      Sample.shape("web"),
      Sample.shape("api"),
      Sample.shape("db", form: .ellipse),
    ]
    #expect(try edited == EditSample.diagram(shapes: shapes))
  }

  @Test
  func `removing a frame moves what it held up to its own container, in order`() throws {
    let diagram = try Self.nestedDiagram()

    let edited = try diagram.applying([.remove(Sample.identifier("system"))])

    let expected = try Sample.diagram(
      shapes: [
        Sample.shape("region", form: .frame),
        Sample.shape("web", container: "region"),
        Sample.shape("inner", form: .frame, container: "region"),
        Sample.shape("api", container: "region"),
        Sample.shape("deep", container: "inner"),
      ],
      connectors: [Sample.connector("web--api", from: "web", to: "api")],
      notes: [Sample.note("note-2", pinnedTo: "web--api")],
    )
    #expect(edited == expected)
  }

  /// `region` holds the frame `system`, which holds `web`, the frame `inner` and `api`;
  /// `inner` holds `deep`. A connector and a note are on `system` itself.
  private static func nestedDiagram() throws -> Diagram {
    try Sample.diagram(
      shapes: [
        Sample.shape("region", form: .frame),
        Sample.shape("web", container: "system"),
        Sample.shape("system", form: .frame, container: "region"),
        Sample.shape("inner", form: .frame, container: "system"),
        Sample.shape("api", container: "system"),
        Sample.shape("deep", container: "inner"),
      ],
      connectors: [
        Sample.connector("web--api", from: "web", to: "api"),
        Sample.connector("system--deep", from: "system", to: "deep"),
      ],
      notes: [
        Sample.note("note-1", pinnedTo: "system"),
        Sample.note("note-2", pinnedTo: "web--api"),
        Sample.note("note-3", pinnedTo: "system--deep"),
      ],
    )
  }
}
