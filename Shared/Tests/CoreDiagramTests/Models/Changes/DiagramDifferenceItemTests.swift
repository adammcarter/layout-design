import CoreDiagram
import Testing

/// Items are matched by id within each list: an id only the later diagram has is added, one
/// only the earlier has is removed, and one in both that differs is changed, with both
/// versions kept.
struct DiagramDifferenceItemTests {
  /// One edit on `EditSample.diagram()` and the ids it should report in each list.
  struct Case: Sendable, CustomTestStringConvertible {
    let testDescription: String
    let makeEdits: @Sendable () throws -> [DiagramEdit]
    var added: [[String]] = [[], [], []]
    var removed: [[String]] = [[], [], []]
    var changed: [[String]] = [[], [], []]
  }

  static let cases = [
    Case(
      testDescription: "an added shape",
      makeEdits: {
        try [.addShape(Sample.shape("cache"))]
      },
      added: [["cache"], [], []],
    ),
    Case(
      testDescription: "an added connector",
      makeEdits: {
        try [.addConnector(Sample.connector("web--db", from: "web", to: "db"))]
      },
      added: [[], ["web--db"], []],
    ),
    Case(
      testDescription: "an added note",
      makeEdits: {
        try [.addNote(Sample.note("note-9", pinnedTo: "db"))]
      },
      added: [[], [], ["note-9"]],
    ),
    Case(
      testDescription: "a removed shape",
      makeEdits: {
        try [.remove(Sample.identifier("db"))]
      },
      removed: [["db"], ["api--db"], ["note-2"]],
    ),
    Case(
      testDescription: "a removed connector",
      makeEdits: {
        try [.remove(Sample.identifier("web--api"))]
      },
      removed: [[], ["web--api"], []],
    ),
    Case(
      testDescription: "a removed note",
      makeEdits: {
        try [.remove(Sample.identifier("note-3"))]
      },
      removed: [[], [], ["note-3"]],
    ),
    Case(
      testDescription: "a changed shape",
      makeEdits: {
        try [.changeShape(Sample.shape("db", form: .ellipse, title: "DB"))]
      },
      changed: [["db"], [], []],
    ),
    Case(
      testDescription: "a changed connector",
      makeEdits: {
        try [.changeConnector(Sample.connector("api--db", from: "web", to: "db"))]
      },
      changed: [[], ["api--db"], []],
    ),
    Case(
      testDescription: "a changed note",
      makeEdits: {
        try [.changeNote(Sample.note("note-3", pinnedTo: "db"))]
      },
      changed: [[], [], ["note-3"]],
    ),
  ]

  @Test(arguments: cases)
  func `an added, removed or changed item is reported in its own list and nowhere else`(
    edit: Case,
  ) throws {
    let before = try EditSample.diagram()
    let after = try before.applying(edit.makeEdits())

    let difference = DiagramDifference(from: before, to: after)

    #expect(Self.ids(\.added, in: difference) == edit.added)
    #expect(Self.ids(\.removed, in: difference) == edit.removed)
    #expect(Self.ids(\.changed, in: difference) == edit.changed)
    #expect(difference.titleChange == nil)
    #expect(!difference.isEmpty)
  }

  @Test
  func `a changed item keeps its old and new versions`() throws {
    let before = try EditSample.diagram()
    let renamed = try Sample.shape("db", form: .ellipse, title: "Orders DB")
    let after = try before.applying([.changeShape(renamed)])

    let difference = DiagramDifference(from: before, to: after)

    let change = try #require(difference.shapes.changed.first)
    #expect(change.before.title == "Title")
    #expect(change.after.title == "Orders DB")
    #expect(change.after == renamed)
    #expect(difference.shapes.changed.count == 1)
  }

  @Test
  func `added items come in the later diagram's order and removed ones in the earlier one's`(
  ) throws {
    let before = try EditSample.diagram()
    let after = try before.applying([
      .insertShape(Sample.shape("zeta"), place: 4),
      .insertShape(Sample.shape("alpha"), place: 0),
      .remove(Sample.identifier("note-3")),
      .remove(Sample.identifier("note-1")),
      .changeShape(Sample.shape("db", form: .ellipse, title: "DB")),
      .changeShape(Sample.shape("system", form: .frame, title: "System")),
    ])

    let difference = DiagramDifference(from: before, to: after)

    #expect(difference.shapes.added.map(\.id.rawValue) == ["alpha", "zeta"])
    #expect(difference.notes.removed.map(\.id.rawValue) == ["note-1", "note-3"])
    #expect(difference.shapes.changed.map(\.after.id.rawValue) == ["system", "db"])
  }

  @Test
  func `an id that leaves one list for another is a removal and an addition`() throws {
    let before = try EditSample.diagram()
    let after = try before.applying([
      .remove(Sample.identifier("note-3")),
      .addShape(Sample.shape("note-3")),
    ])

    let difference = DiagramDifference(from: before, to: after)

    #expect(difference.notes.removed.map(\.id.rawValue) == ["note-3"])
    #expect(difference.shapes.added.map(\.id.rawValue) == ["note-3"])
    #expect(difference.shapes.changed.isEmpty)
    #expect(difference.notes.changed.isEmpty)
  }

  private static func ids(
    _ list: (ItemChangesView) -> [String],
    in difference: DiagramDifference,
  ) -> [[String]] {
    ItemChangesView.all(in: difference).map(list)
  }
}

/// The ids one list of a difference reports, whatever sort of item the list holds.
struct ItemChangesView {
  let added: [String]
  let removed: [String]
  let changed: [String]

  static func all(in difference: DiagramDifference) -> [ItemChangesView] {
    [
      ItemChangesView(
        added: difference.shapes.added.map(\.id.rawValue),
        removed: difference.shapes.removed.map(\.id.rawValue),
        changed: difference.shapes.changed.map(\.after.id.rawValue),
      ),
      ItemChangesView(
        added: difference.connectors.added.map(\.id.rawValue),
        removed: difference.connectors.removed.map(\.id.rawValue),
        changed: difference.connectors.changed.map(\.after.id.rawValue),
      ),
      ItemChangesView(
        added: difference.notes.added.map(\.id.rawValue),
        removed: difference.notes.removed.map(\.id.rawValue),
        changed: difference.notes.changed.map(\.after.id.rawValue),
      ),
    ]
  }
}
