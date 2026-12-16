import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// A change from outside says what it made differ, the shapes, notes and figures it added, and
/// what arrives with them; two changes fold into one from the diagram before the older to the
/// diagram after the newer.
@MainActor
struct OutsideChangeTests {
  private static func identifiers(_ names: [String]) throws -> Set<ItemIdentifier> {
    try Set(names.map(ItemIdentifier.init(validating:)))
  }

  /// The boxes `a`, `b` and `c`, with more added at the places given.
  private static func diagram(adding added: [String: Point] = [:]) throws -> Diagram {
    try ArrivalStage.diagram(adding: added)
  }

  private static func arrow(
    from start: String,
    to end: String,
  ) throws -> DiagramConnector {
    try DiagramConnector(
      id: ItemIdentifier(validating: "\(start)--\(end)"),
      from: ItemIdentifier(validating: start),
      to: ItemIdentifier(validating: end),
      label: "",
      subtitle: "",
      line: DiagramStroke(color: nil, width: 1, pattern: .solid),
      startHead: nil,
      endHead: .filled,
      badge: nil,
      isCrossedOut: false,
      presetName: nil,
    )
  }

  @Test
  func `a change says its difference, what it added, and what arrives with it`() throws {
    let before = try Self.diagram()
    let after = try Self.diagram(adding: ["new": Point(x: 500, y: 0)])
      .applying([.addConnector(Self.arrow(from: "a", to: "new"))])
      .applying([.addConnector(Self.arrow(from: "b", to: "c"))])

    let change = OutsideChange(number: 7, from: before, to: after)

    #expect(change.number == 7)
    #expect(change.difference == DiagramDifference(from: before, to: after))
    #expect(try change.items == Self.identifiers(["new"]))
    #expect(try change.arriving == Self.identifiers(["new", "a--new"]))
  }

  @Test(arguments: [
    ("nothing", [:] as [String: Point]),
    ("a box", ["c": Point(x: 0, y: 200)]),
  ])
  func `a change that adds no shape, note or figure has nothing to show or arrive`(
    name _: String,
    removed: [String: Point],
  ) throws {
    let before = try Self.diagram()
    let after = try before.applying(removed.keys.map { name in
      try .remove(ItemIdentifier(validating: name))
    })

    let change = OutsideChange(number: 1, from: before, to: after)

    #expect(change.items.isEmpty)
    #expect(change.arriving.isEmpty)
    #expect(change.difference.isEmpty == removed.isEmpty)
  }

  @Test
  func `two changes fold into one under the newer number, both additions arriving`() throws {
    let base = try Self.diagram()
    let one = try Self.diagram(adding: ["one": Point(x: 500, y: 0)])
    let two = try Self.diagram(adding: ["one": Point(x: 500, y: 0), "two": Point(x: 500, y: 200)])
    let older = OutsideChange(number: 2, from: base, to: one)
    let newer = OutsideChange(number: 3, from: one, to: two)

    let folded = older.folding(newer)

    #expect(folded == OutsideChange(number: 3, from: base, to: two))
    #expect(try folded.items == Self.identifiers(["one", "two"]))
  }

  @Test
  func `what the older change added and the newer took away is gone from the fold`() throws {
    let base = try Self.diagram()
    let added = try Self.diagram(adding: ["new": Point(x: 500, y: 0)])
    let older = OutsideChange(number: 1, from: base, to: added)
    let newer = OutsideChange(number: 2, from: added, to: base)

    let folded = older.folding(newer)

    #expect(folded.number == 2)
    #expect(folded.difference.isEmpty)
    #expect(folded.items.isEmpty)
    #expect(folded.arriving.isEmpty)
  }

  @Test
  func `an arrow the newer change draws to a box the older added arrives with it`() throws {
    let base = try Self.diagram()
    let added = try Self.diagram(adding: ["new": Point(x: 500, y: 0)])
    let joined = try added.applying([.addConnector(Self.arrow(from: "a", to: "new"))])
    let older = OutsideChange(number: 1, from: base, to: added)
    let newer = OutsideChange(number: 2, from: added, to: joined)
    try #require(newer.arriving.isEmpty)

    let folded = older.folding(newer)

    #expect(try folded.arriving == Self.identifiers(["new", "a--new"]))
  }
}
