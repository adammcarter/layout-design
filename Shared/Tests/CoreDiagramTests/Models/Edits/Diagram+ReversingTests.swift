import CoreDiagram
import CoreGeometry
import Testing

struct DiagramReversingTests {
  /// The sample diagram, or the same with another title, `db` placed and
  /// `api` sized, and `note-3` placed.
  private static func base(isPlaced: Bool) throws -> Diagram {
    guard isPlaced else {
      return try EditSample.diagram()
    }

    var notes = try EditSample.notes()
    notes[2].position = EditSample.position(x: -30, y: 15, isPlacedByPerson: false)
    var shapes = try EditSample.shapes()
    shapes[2].size = Size(width: 150, height: 70)
    shapes[3].position = EditSample.position(x: 400, y: 120)
    return try EditSample.diagram(
      title: "Placed",
      shapes: shapes,
      notes: notes,
    )
  }

  @Test(arguments: oneKindBatches + mixedBatches + addingBatches, [false, true])
  func `a batch and then its reverse give the diagram back exactly`(
    batch: EditBatch,
    isPlaced: Bool,
  ) throws {
    let diagram = try Self.base(isPlaced: isPlaced)
    let edits = try batch.makeEdits()
    let edited = try diagram.applying(edits)

    let reversed = try #require(try diagram.reversing(edits))

    #expect(edited != diagram)
    #expect(try edited.applying(reversed) == diagram)
  }

  @Test(arguments: oneKindBatches + mixedBatches)
  func `the reverse of the reverse, taken on the edited diagram, gives it again`(
    batch: EditBatch,
  ) throws {
    let diagram = try EditSample.diagram()
    let edits = try batch.makeEdits()
    let edited = try diagram.applying(edits)
    let reversed = try #require(try diagram.reversing(edits))

    let again = try #require(try edited.reversing(reversed))

    #expect(try diagram.applying(again) == edited)
  }

  @Test
  func `a move from no place is reversed to no place, and the batch is taken back last first`(
  ) throws {
    let diagram = try EditSample.diagram()
    let database = try Sample.identifier("db")
    let place = EditSample.position(x: 10, y: 20)

    let reversed = try diagram.reversing([.setTitle("Checkout"), .move(database, to: place)])

    #expect(reversed == [.move(database, to: nil), .setTitle("Shop")])
  }

  @Test
  func `an added item is taken back by removing it`() throws {
    let diagram = try EditSample.diagram()
    let cache = try EditSample.shape("cache")
    let note = try Sample.note("note-4", pinnedTo: "cache")

    let reversed = try diagram.reversing([.addShape(cache), .addNote(note)])

    #expect(reversed == [.remove(note.id), .remove(cache.id)])
  }

  @Test(arguments: [
    EditBatch(testDescription: "a removal alone") {
      try [.remove(Sample.identifier("note-3"))]
    },
    EditBatch(testDescription: "a removal after a move") {
      try [
        .move(Sample.identifier("db"), to: EditSample.position(x: 1, y: 2)),
        .remove(Sample.identifier("web--api")),
      ]
    },
  ])
  func `a batch holding a removal is reversed too`(batch: EditBatch) throws {
    let diagram = try EditSample.diagram()
    let edits = try batch.makeEdits()

    let reversed = try #require(try diagram.reversing(edits))

    #expect(try diagram.applying(edits).applying(reversed) == diagram)
  }

  @Test(arguments: refusedBatches)
  func `a batch the diagram refuses throws what applying it throws`(batch: EditBatch) throws {
    let diagram = try EditSample.diagram()
    let edits = try batch.makeEdits()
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

extension DiagramReversingTests {
  static let oneKindBatches: [EditBatch] = [
    EditBatch(testDescription: "a new title") {
      [.setTitle("Checkout")]
    },
    EditBatch(testDescription: "a new direction") {
      [.setDirection(.right)]
    },
    EditBatch(testDescription: "a changed shape") {
      try [.changeShape(EditSample.shape("api", form: .diamond, title: "Gateway"))]
    },
    EditBatch(testDescription: "a changed connector") {
      var changed = try Sample.connector("web--api", from: "api", to: "web")
      changed.label = "calls"
      return [.changeConnector(changed)]
    },
    EditBatch(testDescription: "a changed note") {
      var changed = try Sample.note("note-2", pinnedTo: "db")
      changed.text = "Moved to the database"
      return [.changeNote(changed)]
    },
    EditBatch(testDescription: "a shape moved from no place") {
      try [.move(Sample.identifier("db"), to: EditSample.position(x: -12.5, y: 300))]
    },
    EditBatch(testDescription: "a note moved from no place") {
      try [
        .move(
          Sample.identifier("note-3"),
          to: EditSample.position(x: 40, y: -8, isPlacedByPerson: false),
        ),
      ]
    },
    EditBatch(testDescription: "a shape given a size") {
      try [.resize(Sample.identifier("api"), to: Size(width: 120, height: 60))]
    },
  ]

  static let mixedBatches: [EditBatch] = [
    EditBatch(testDescription: "every box and note pinned, as a first drag saves") {
      try ["system", "web", "api", "db", "note-1", "note-2", "note-3"].enumerated()
        .map { index, name in
          try .move(
            Sample.identifier(name),
            to: EditSample.position(x: Double(index) * 50, y: 7, isPlacedByPerson: index == 1),
          )
        }
    },
    EditBatch(testDescription: "one shape moved twice, then sent back to auto-layout") {
      let database = try Sample.identifier("db")
      return [
        .move(database, to: EditSample.position(x: 1, y: 2)),
        .move(database, to: EditSample.position(x: 3, y: 4)),
        .resize(database, to: Size(width: 80, height: 80)),
        .move(database, to: nil),
      ]
    },
    EditBatch(testDescription: "one shape changed twice and resized twice") {
      let api = try Sample.identifier("api")
      return try [
        .changeShape(EditSample.shape("api", title: "First", container: "system")),
        .resize(api, to: Size(width: 100, height: 50)),
        .changeShape(EditSample.shape("api", form: .ellipse, title: "Second")),
        .resize(api, to: Size(width: 200, height: 90)),
      ]
    },
    EditBatch(testDescription: "title and direction set twice, a note changed and moved") {
      var note = try Sample.note("note-1")
      note.text = "Pinned to nothing now"
      return try [
        .setTitle("One"),
        .setDirection(.right),
        .changeNote(note),
        .move(note.id, to: EditSample.position(x: 5, y: 5)),
        .setTitle("Two"),
        .setDirection(.down),
      ]
    },
  ]

  static let addingBatches: [EditBatch] = [
    EditBatch(testDescription: "an added shape") {
      try [.addShape(EditSample.shape("cache", container: "system"))]
    },
    EditBatch(testDescription: "an added connector") {
      try [.addConnector(Sample.connector("web--db", from: "web", to: "db"))]
    },
    EditBatch(testDescription: "an added note") {
      try [.addNote(Sample.note("note-4", pinnedTo: "db"))]
    },
    EditBatch(testDescription: "a frame added, a shape moved into it, then joined and noted") {
      var orders = try EditSample.shape("db", form: .ellipse, container: "store")
      orders.title = "Orders"
      return try [
        .addShape(EditSample.shape("store", form: .frame)),
        .changeShape(orders),
        .addShape(EditSample.shape("cache", container: "store")),
        .addConnector(Sample.connector("cache--db", from: "cache", to: "db")),
        .addNote(Sample.note("note-4", pinnedTo: "cache--db")),
        .move(Sample.identifier("cache"), to: EditSample.position(x: 9, y: 9)),
      ]
    },
  ]

  static let refusedBatches: [EditBatch] = [
    EditBatch(testDescription: "a move of an item that is not there") {
      try [.move(Sample.identifier("queue"), to: nil)]
    },
    EditBatch(testDescription: "an added shape with a taken id, after a good move") {
      try [
        .move(Sample.identifier("db"), to: EditSample.position(x: 1, y: 1)),
        .addShape(Sample.shape("web")),
      ]
    },
    EditBatch(testDescription: "a resize the diagram's rules refuse") {
      try [.resize(Sample.identifier("api"), to: Size(width: 10, height: 10))]
    },
    EditBatch(testDescription: "a removal and then a move of what it removed") {
      let note = try Sample.identifier("note-3")
      return [.remove(note), .move(note, to: nil)]
    },
  ]
}
