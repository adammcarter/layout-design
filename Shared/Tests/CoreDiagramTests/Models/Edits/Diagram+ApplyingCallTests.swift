import CoreDiagram
import Testing

/// What holds for a whole call: its edits run in order, and it changes all or nothing.
struct DiagramApplyingCallTests {
  @Test
  func `no edits give back the same diagram`() throws {
    let diagram = try EditSample.diagram()

    let edited = try diagram.applying([])

    #expect(edited == diagram)
  }

  @Test
  func `a shape and then a connector to it can be added in one call`() throws {
    let diagram = try EditSample.diagram()
    let cache = try Sample.shape("cache")
    let connector = try Sample.connector("api--cache", from: "api", to: "cache")

    let edited = try diagram.applying([
      .addShape(cache),
      .addConnector(connector),
    ])

    let expected = try EditSample.diagram(
      shapes: EditSample.shapes() + [cache],
      connectors: EditSample.connectors() + [connector],
    )
    #expect(edited == expected)
  }

  @Test
  func `a connector before the shape it ends at is refused`() throws {
    let diagram = try EditSample.diagram()
    let cache = try Sample.shape("cache")
    let connector = try Sample.connector("api--cache", from: "api", to: "cache")

    #expect(
      throws: DiagramError.connectorEndNotFound(
        connector: connector.id,
        end: cache.id,
      ),
    ) {
      try diagram.applying([
        .addConnector(connector),
        .addShape(cache),
      ])
    }
  }

  @Test
  func `a call whose third edit is refused changes nothing`() throws {
    let diagram = try EditSample.diagram()
    let before = diagram
    let ghost = try Sample.identifier("ghost")

    #expect(throws: DiagramError.itemNotFound(ghost)) {
      try diagram.applying([
        .setTitle("Checkout"),
        .addShape(Sample.shape("cache")),
        .remove(ghost),
        .setDirection(.right),
      ])
    }
    #expect(diagram == before)
    #expect(try diagram == EditSample.diagram())
  }

  @Test
  func `a call whose result breaks a rule only at the end is refused`() throws {
    let diagram = try EditSample.diagram()
    let rectangle = try Sample.shape("system")
    let web = try Sample.identifier("web")

    #expect(
      throws: DiagramError.containerNotAFrame(
        shape: web,
        container: rectangle.id,
      ),
    ) {
      try diagram.applying([
        .setTitle("Checkout"),
        .changeShape(rectangle),
      ])
    }
    #expect(try diagram == EditSample.diagram())
  }

  @Test
  func `a rule broken in the middle of a call and mended before its end is allowed`() throws {
    let diagram = try EditSample.diagram()
    let rectangle = try Sample.shape("system")
    let frame = try Sample.shape("system", form: .frame)

    let edited = try diagram.applying([
      .changeShape(rectangle),
      .resize(Sample.identifier("web"), to: .init(width: 1, height: 1)),
      .resize(Sample.identifier("web"), to: nil),
      .changeShape(frame),
    ])

    #expect(try edited == EditSample.diagram())
  }

  @Test
  func `an id freed by a removal can be added again in the same call`() throws {
    let diagram = try EditSample.diagram()
    let connector = try Sample.connector("api--db", from: "db", to: "web")

    let edited = try diagram.applying([
      .remove(Sample.identifier("api")),
      .addConnector(connector),
    ])

    let expected = try EditSample.diagram(
      shapes: [
        Sample.shape("system", form: .frame),
        Sample.shape("web", container: "system"),
        Sample.shape("db", form: .ellipse),
      ],
      connectors: [connector],
      notes: [Sample.note("note-1", pinnedTo: "web"), Sample.note("note-3")],
    )
    #expect(edited == expected)
  }

  @Test
  func `a note id freed by a removal can be added again in the same call`() throws {
    let diagram = try EditSample.diagram()
    let note = try Sample.note("note-2", pinnedTo: "db")

    let edited = try diagram.applying([
      .remove(Sample.identifier("api--db")),
      .addNote(note),
    ])

    let expected = try EditSample.diagram(
      connectors: [Sample.connector("web--api", from: "web", to: "api")],
      notes: [Sample.note("note-1", pinnedTo: "web"), Sample.note("note-3"), note],
    )
    #expect(edited == expected)
  }

  @Test
  func `a thousand added shapes all land in order`() throws {
    let diagram = try EditSample.diagram()
    let added = try (1 ... 1000).map { number in
      try Sample.shape("box-\(number)", container: "system")
    }

    let edited = try diagram.applying(added.map(DiagramEdit.addShape))

    #expect(try edited == EditSample.diagram(shapes: EditSample.shapes() + added))
  }
}
