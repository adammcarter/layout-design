import CoreDiagram
import Testing

/// A reorder moves one shape, connector or note to a place in its own list, keeps every other
/// item in its order and changes nothing else; it is refused, changing nothing, for an item that
/// is not there or a place its list does not have; and its reverse gives the diagram back
/// exactly, the order of every list included.
struct DiagramApplyingReorderTests {
  /// One reorder: the item, the place it goes to, and the order of its list afterwards.
  struct Case: Sendable, CustomTestStringConvertible {
    let item: String
    let place: Int
    let order: [String]

    var testDescription: String {
      "\(item) to place \(place)"
    }
  }

  static let cases = [
    Case(item: "db", place: 0, order: ["db", "system", "web", "api"]),
    Case(item: "system", place: 3, order: ["web", "api", "db", "system"]),
    Case(item: "web", place: 2, order: ["system", "api", "web", "db"]),
    Case(item: "web--api", place: 1, order: ["api--db", "web--api"]),
    Case(item: "note-3", place: 0, order: ["note-3", "note-1", "note-2"]),
    Case(item: "note-1", place: 1, order: ["note-2", "note-1", "note-3"]),
  ]

  /// The ids of the list the item is in, in the diagram's order.
  static func list(
    holding item: String,
    in diagram: Diagram,
  ) -> [String] {
    let lists = [
      diagram.shapes.map(\.id.rawValue),
      diagram.connectors.map(\.id.rawValue),
      diagram.notes.map(\.id.rawValue),
    ]
    return lists.first { list in
      list.contains(item)
    } ?? []
  }

  @Test(arguments: cases)
  func `a reorder puts the item at its place and keeps every other item and list as it was`(
    reorder: Case,
  ) throws {
    let diagram = try EditSample.diagram()

    let edited = try diagram.applying([.reorder(
      Sample.identifier(reorder.item),
      place: reorder.place,
    )])

    #expect(Self.list(holding: reorder.item, in: edited) == reorder.order)
    #expect(Set(edited.shapes) == Set(diagram.shapes))
    #expect(Set(edited.connectors) == Set(diagram.connectors))
    #expect(Set(edited.notes) == Set(diagram.notes))
    #expect(edited.title == diagram.title)
  }

  @Test(arguments: cases)
  func `a reorder and then its reverse give the diagram back exactly, in the same order`(
    reorder: Case,
  ) throws {
    let diagram = try EditSample.diagram()
    let edits = try [DiagramEdit.reorder(Sample.identifier(reorder.item), place: reorder.place)]
    let edited = try diagram.applying(edits)

    let reversed = try #require(try diagram.reversing(edits))

    #expect(edited != diagram)
    #expect(try edited.applying(reversed) == diagram)
  }

  @Test
  func `a batch of reorders and moves is reversed exactly, each list in its first order`() throws {
    let diagram = try EditSample.diagram()
    let edits = try [
      DiagramEdit.reorder(Sample.identifier("web"), place: 3),
      .reorder(Sample.identifier("system"), place: 3),
      .move(Sample.identifier("db"), to: EditSample.position(x: 10, y: 20)),
      .reorder(Sample.identifier("note-1"), place: 2),
      .reorder(Sample.identifier("note-3"), place: 0),
      .reorder(Sample.identifier("api--db"), place: 0),
    ]
    let edited = try diagram.applying(edits)
    try #require(edited.shapes.map(\.id.rawValue) == ["api", "db", "web", "system"])

    let reversed = try #require(try diagram.reversing(edits))

    #expect(try edited.applying(reversed) == diagram)
  }

  @Test
  func `a reorder naming an item that is not there is refused`() throws {
    let diagram = try EditSample.diagram()
    let missing = try Sample.identifier("missing")

    #expect(throws: DiagramError.itemNotFound(missing)) {
      try diagram.applying([.reorder(missing, place: 0)])
    }
  }

  @Test(arguments: [("web", -1), ("web", 4), ("web--api", 2), ("note-1", 3)])
  func `a reorder to a place its list does not have is refused`(
    item: String,
    place: Int,
  ) throws {
    let diagram = try EditSample.diagram()
    let identifier = try Sample.identifier(item)

    #expect(throws: DiagramError.placeOutOfRange(item: identifier, place: place)) {
      try diagram.applying([.reorder(identifier, place: place)])
    }
  }
}
