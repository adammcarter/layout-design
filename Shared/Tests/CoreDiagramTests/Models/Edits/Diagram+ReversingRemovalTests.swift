import CoreDiagram
import CoreGeometry
import Testing

/// A removal is taken back by putting back everything it took, each at its place in its list.
struct DiagramReversingRemovalTests {
  /// One removal of each kind of item, and of the first and the last of each list.
  static let removals: [String] = [
    "api",
    "web--api",
    "note-4",
    "system",
    "web",
    "outer",
    "cache",
    "cache--db",
    "note-1",
    "note-5",
  ]

  @Test(arguments: removals)
  func `a removal and then its reverse give the diagram back exactly, in the same order`(
    name: String,
  ) throws {
    let diagram = try RemovalSample.diagram()
    let edits = try [DiagramEdit.remove(Sample.identifier(name))]
    let edited = try diagram.applying(edits)

    let reversed = try #require(try diagram.reversing(edits))

    #expect(edited != diagram)
    #expect(try edited.applying(reversed) == diagram)
  }

  @Test
  func `an arrow's removal is reversed by putting it and its note back at their places`() throws {
    let diagram = try RemovalSample.diagram()
    let arrow = try #require(diagram.connectors.first)
    let note = try #require(diagram.notes.last)

    let reversed = try diagram.reversing([.remove(arrow.id)])

    #expect(reversed == [.insertConnector(arrow, place: 0), .insertNote(note, place: 4)])
  }

  @Test
  func `a group's removal is reversed by putting it back and giving its boxes back to it`(
  ) throws {
    let diagram = try RemovalSample.diagram()
    let shapes = diagram.shapes

    let reversed = try diagram.reversing([.remove(Sample.identifier("system"))])

    #expect(reversed == [
      .insertShape(shapes[1], place: 1),
      .changeShape(shapes[2]),
      .changeShape(shapes[3]),
    ])
  }

  @Test(arguments: batches)
  func `a batch holding removals and then its reverse give the diagram back exactly`(
    batch: EditBatch,
  ) throws {
    let diagram = try RemovalSample.diagram()
    let edits = try batch.makeEdits()
    let edited = try diagram.applying(edits)

    let reversed = try #require(try diagram.reversing(edits))

    #expect(edited != diagram)
    #expect(try edited.applying(reversed) == diagram)
  }

  @Test(arguments: batches + removals.map { name in
    EditBatch(testDescription: "a removal of \(name)") {
      try [.remove(Sample.identifier(name))]
    }
  })
  func `the reverse of the reverse, taken on the edited diagram, removes the same again`(
    batch: EditBatch,
  ) throws {
    let diagram = try RemovalSample.diagram()
    let edits = try batch.makeEdits()
    let edited = try diagram.applying(edits)
    let reversed = try #require(try diagram.reversing(edits))

    let again = try #require(try edited.reversing(reversed))

    #expect(try diagram.applying(again) == edited)
  }

  @Test
  func `a box removed and then its own arrow is refused as applying refuses it`() throws {
    let diagram = try RemovalSample.diagram()
    let edits = try [
      DiagramEdit.remove(Sample.identifier("api")),
      .remove(Sample.identifier("api--db")),
    ]
    var expected: DiagramError?
    do throws(DiagramError) {
      _ = try diagram.applying(edits)
    } catch {
      expected = error
    }
    let error = try #require(expected)

    #expect(throws: error) {
      try diagram.reversing(edits)
    }
  }
}

extension DiagramReversingRemovalTests {
  static let batches: [EditBatch] = [
    EditBatch(testDescription: "several removals") {
      try [
        .remove(Sample.identifier("api")),
        .remove(Sample.identifier("note-3")),
        .remove(Sample.identifier("cache")),
      ]
    },
    EditBatch(testDescription: "removals mixed with moves and changes") {
      let database = try Sample.identifier("db")
      return try [
        .move(database, to: EditSample.position(x: 9, y: 9)),
        .remove(Sample.identifier("web")),
        .changeShape(EditSample.shape("db", form: .diamond, title: "Store")),
        .setTitle("Fewer"),
        .resize(Sample.identifier("api"), to: Size(width: 140, height: 70)),
        .remove(Sample.identifier("note-3")),
        .move(Sample.identifier("note-2"), to: EditSample.position(x: 1, y: 2)),
      ]
    },
    EditBatch(testDescription: "a group removed and then a box it held") {
      try [.remove(Sample.identifier("system")), .remove(Sample.identifier("api"))]
    },
    EditBatch(testDescription: "a box removed and another added with its id") {
      try [
        .remove(Sample.identifier("cache")),
        .addShape(EditSample.shape("cache", form: .ellipse, title: "New cache")),
      ]
    },
    EditBatch(testDescription: "both ends of an arrow removed, the second first") {
      try [.remove(Sample.identifier("db")), .remove(Sample.identifier("web"))]
    },
  ]
}
