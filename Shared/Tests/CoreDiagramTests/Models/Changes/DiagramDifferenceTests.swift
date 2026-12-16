import CoreDiagram
import CoreGeometry
import Testing

/// A difference is empty exactly when the two diagrams are the same, reports the title and the
/// direction with their old and new values, and counts as noticeable unless only layout moved.
struct DiagramDifferenceTests {
  static let batches: [EditBatch] = [
    EditBatch(testDescription: "no edits") {
      []
    },
    EditBatch(testDescription: "a new title") {
      [.setTitle("Store")]
    },
    EditBatch(testDescription: "a new direction") {
      [.setDirection(.right)]
    },
    EditBatch(testDescription: "an added note") {
      try [.addNote(Sample.note("note-9"))]
    },
    EditBatch(testDescription: "a removed connector") {
      try [.remove(Sample.identifier("web--api"))]
    },
    EditBatch(testDescription: "a reorder") {
      try [.reorder(Sample.identifier("db"), place: 0)]
    },
    EditBatch(testDescription: "a layout place") {
      try [.move(
        Sample.identifier("db"),
        to: EditSample.position(x: 1, y: 2, isPlacedByPerson: false),
      )]
    },
    EditBatch(testDescription: "a person's move") {
      try [.move(Sample.identifier("db"), to: EditSample.position(x: 1, y: 2))]
    },
    EditBatch(testDescription: "a resize") {
      try [.resize(Sample.identifier("db"), to: Size(width: 90, height: 90))]
    },
    EditBatch(testDescription: "a change of title and a reorder back") {
      try [
        .changeShape(EditSample.shape("api", title: "API", container: "system")),
        .reorder(Sample.identifier("api"), place: 0),
        .reorder(Sample.identifier("api"), place: 2),
      ]
    },
  ]

  @Test
  func `identical diagrams have an empty difference`() throws {
    let diagrams = try [
      Diagram(title: "Empty", direction: .down),
      EditSample.diagram(),
      RemovalSample.diagram(),
    ]

    for diagram in diagrams {
      let difference = DiagramDifference(from: diagram, to: diagram)

      #expect(difference.isEmpty)
      #expect(!difference.isNoticeable)
      #expect(difference.titleChange == nil)
      #expect(difference.shapes.added.isEmpty)
    }
  }

  @Test(arguments: batches)
  func `a difference is empty exactly when the two diagrams are equal`(batch: EditBatch) throws {
    let before = try EditSample.diagram()
    let after = try before.applying(batch.makeEdits())

    let difference = DiagramDifference(from: before, to: after)

    #expect(difference.isEmpty == (before == after))
  }

  @Test
  func `a new title is reported with the old and the new`() throws {
    let before = try EditSample.diagram()
    let after = try before.applying([.setTitle("Store")])

    let difference = DiagramDifference(from: before, to: after)

    #expect(difference.titleChange?.before == "Shop")
    #expect(difference.titleChange?.after == "Store")
    #expect(difference.directionChange == nil)
    #expect(!difference.isEmpty)
    #expect(difference.isNoticeable)
  }

  @Test
  func `a new direction is reported with the old and the new`() throws {
    let before = try EditSample.diagram()
    let after = try before.applying([.setDirection(.right)])

    let difference = DiagramDifference(from: before, to: after)

    #expect(difference.directionChange?.before == .down)
    #expect(difference.directionChange?.after == .right)
    #expect(difference.titleChange == nil)
    #expect(difference.isNoticeable)
  }

  @Test(arguments: batches)
  func `a difference is noticeable unless the diagrams are equal or only layout placed items`(
    batch: EditBatch,
  ) throws {
    let before = try EditSample.diagram()
    let after = try before.applying(batch.makeEdits())

    let difference = DiagramDifference(from: before, to: after)

    let isLayoutOnly = batch.testDescription == "a layout place"
    #expect(difference.isNoticeable == (before != after && !isLayoutOnly))
  }

  @Test
  func `the same two diagrams always give the same difference`() throws {
    let before = try RemovalSample.diagram()
    let after = try before.applying([
      .remove(Sample.identifier("api")),
      .setTitle("Fewer"),
      .reorder(Sample.identifier("cache"), place: 0),
    ])

    let first = DiagramDifference(from: before, to: after)
    let second = DiagramDifference(from: before, to: after)

    #expect(first == second)
    #expect(first.shapes.removed.map(\.id.rawValue) == ["api"])
  }
}
