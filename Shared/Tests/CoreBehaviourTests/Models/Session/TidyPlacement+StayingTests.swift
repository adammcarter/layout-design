import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Tidy Up leaves a selection already laid out as the layout would lay it out exactly where it
/// stands, however near something else stands; only a selection whose layout among itself
/// changes is placed among its surroundings.
struct TidyPlacementStayingTests {
  /// `a` at (200, 200) and `b` at (340, 200), a row as the layout lays them out flowing
  /// right, with the other shapes and notes.
  static func laidOut(
    others: [DiagramShape] = [],
    notes: [DiagramNote] = [],
  ) throws -> Diagram {
    try Diagram(
      title: "Laid out",
      direction: .right,
      shapes: others + [
        TidyRoomSample.box("a", x: 200, y: 200),
        TidyRoomSample.box("b", x: 340, y: 200),
      ],
      connectors: [Sample.connector("a--b", from: "a", to: "b")],
      notes: notes,
    )
  }

  /// The row laid out with a box, a group or a note card nearer than the box gap.
  static func laidOut(near: String) throws -> Diagram {
    switch near {
    case "a box":
      try laidOut(others: [TidyRoomSample.box("o", x: 470, y: 200)])
    case "a group":
      try laidOut(others: [
        TidyRoomSample.group("edge"),
        TidyRoomSample.box("gateway", x: 200, y: 310, container: "edge"),
      ])
    default:
      try laidOut(notes: [Sample.note("note-1", at: Point(x: 200, y: 270))])
    }
  }

  @Test(arguments: ["a box", "a group", "a note card"])
  func `a selection already laid out stays put however near something stands`(
    near: String,
  ) throws {
    let diagram = try Self.laidOut(near: near)

    let (edits, _) = try TidySample.tidy(selecting: ["a", "b"], in: diagram)

    #expect(edits.isEmpty)
  }

  @Test
  func `after a Tidy Up that found nowhere clear, a second one is nothing to do`() throws {
    let (edits, after) = try TidySample.tidy(
      selecting: ["a", "b"],
      in: TidyRoomSample.denseGrid(),
    )
    try #require(!edits.isEmpty)

    let (again, _) = try TidySample.tidy(selecting: ["a", "b"], in: after)

    #expect(again.isEmpty)
  }

  @Test
  func `the room search may use the place the tidied shapes stood in`() throws {
    let wall = try Sample.shape(
      "wall",
      at: Point(x: 95, y: 60),
      size: Size(width: 100, height: 360),
    )
    let diagram = try TidyRoomSample.pair(.down, others: [wall])
    let old = Rect(x: 200, y: 200, width: 130, height: 50)

    let (_, after) = try TidySample.tidy(selecting: ["a", "b"], in: diagram)

    let frames = Sample.frames(in: DragSample.scene(of: after))
    let first = try #require(frames["a"])
    let second = try #require(frames["b"])
    let block = first.union(second)
    #expect(block.intersects(old), "block at \(block)")
    #expect(try TidyRoomSample.gap(between: block, and: #require(frames["wall"])) >= 39.5)
  }
}
