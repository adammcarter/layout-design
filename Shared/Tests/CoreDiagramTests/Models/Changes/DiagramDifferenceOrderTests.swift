import CoreDiagram
import Testing

/// A list is reordered when the items both diagrams have stand in another order; an item
/// added or removed does not by itself reorder the rest.
struct DiagramDifferenceOrderTests {
  static let reorders: [EditBatch] = [
    EditBatch(testDescription: "shapes") {
      try [.reorder(Sample.identifier("db"), place: 0)]
    },
    EditBatch(testDescription: "connectors") {
      try [.reorder(Sample.identifier("web--api"), place: 1)]
    },
    EditBatch(testDescription: "notes") {
      try [.reorder(Sample.identifier("note-1"), place: 2)]
    },
  ]

  static let nonReorders: [EditBatch] = [
    EditBatch(testDescription: "an insert at the front") {
      try [.insertShape(Sample.shape("cache"), place: 0)]
    },
    EditBatch(testDescription: "an insert in the middle") {
      try [.insertNote(Sample.note("note-9"), place: 1)]
    },
    EditBatch(testDescription: "a removal from the middle") {
      try [.remove(Sample.identifier("note-2"))]
    },
    EditBatch(testDescription: "a removal and an add at the end") {
      try [
        .remove(Sample.identifier("web--api")),
        .addConnector(Sample.connector("web--db", from: "web", to: "db")),
      ]
    },
    EditBatch(testDescription: "a reorder and its reverse") {
      try [
        .reorder(Sample.identifier("api"), place: 0),
        .reorder(Sample.identifier("api"), place: 2),
      ]
    },
  ]

  @Test(arguments: zip(
    reorders,
    [[true, false, false], [false, true, false], [false, false, true]],
  ))
  func `a reorder is reported for its own list only`(
    reorder: EditBatch,
    lists: [Bool],
  ) throws {
    let before = try EditSample.diagram()
    let after = try before.applying(reorder.makeEdits())

    let difference = DiagramDifference(from: before, to: after)

    let reordered = [
      difference.shapes.isReordered,
      difference.connectors.isReordered,
      difference.notes.isReordered,
    ]
    #expect(reordered == lists)
    #expect(difference.shapes.changed.isEmpty)
    #expect(difference.connectors.changed.isEmpty)
    #expect(difference.notes.changed.isEmpty)
    #expect(!difference.isEmpty)
    #expect(difference.isNoticeable)
  }

  @Test(arguments: nonReorders)
  func `an item added or removed does not reorder the rest`(batch: EditBatch) throws {
    let before = try EditSample.diagram()
    let after = try before.applying(batch.makeEdits())

    let difference = DiagramDifference(from: before, to: after)

    #expect(!difference.shapes.isReordered)
    #expect(!difference.connectors.isReordered)
    #expect(!difference.notes.isReordered)
  }

  @Test
  func `a reorder among added and removed items is still reported`() throws {
    let before = try EditSample.diagram()
    let after = try before.applying([
      .insertShape(Sample.shape("cache"), place: 0),
      .remove(Sample.identifier("web")),
      .reorder(Sample.identifier("db"), place: 1),
    ])

    let difference = DiagramDifference(from: before, to: after)

    #expect(difference.shapes.isReordered)
    #expect(difference.shapes.added.map(\.id.rawValue) == ["cache"])
    #expect(difference.shapes.removed.map(\.id.rawValue) == ["web"])
  }
}
