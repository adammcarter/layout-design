import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Where Tidy Up puts a tidied selection: laid out among themselves as before, the block goes to
/// the first clear spot of centred on where the selection was, then anchored to a corner or the
/// middle of a side of it, nearest first, then the room search's spot; a spot is clear when it
/// keeps the box gap to every box and group that stays and the notes' own room to every card.
struct TidyPlacementTests {
  /// A layout around `a` and `b`, and where Tidy Up of the two puts each.
  struct Case: Sendable, CustomTestStringConvertible {
    let name: String
    let first: Point
    let second: Point

    var testDescription: String {
      name
    }

    /// The diagram the case is named for.
    func diagram() throws -> Diagram {
      try TidyRoomSample.layouts[name]?() ?? TidyRoomSample.pair(.right)
    }
  }

  nonisolated static let cases = [
    Case(name: "open room all round", first: Point(x: 145, y: 205), second: Point(x: 285, y: 205)),
    Case(
      name: "the owner's: a group just to the right, a note below",
      first: Point(x: 90, y: 205),
      second: Point(x: 230, y: 205),
    ),
    Case(name: "blocked on the right", first: Point(x: 90, y: 205), second: Point(x: 230, y: 205)),
    Case(name: "blocked on the left", first: Point(x: 200, y: 205), second: Point(x: 340, y: 205)),
    Case(name: "blocked above", first: Point(x: 215, y: 200), second: Point(x: 215, y: 280)),
    Case(name: "blocked below", first: Point(x: 215, y: 130), second: Point(x: 215, y: 210)),
    Case(
      name: "a note card near the row but not under it",
      first: Point(x: 145, y: 205),
      second: Point(x: 285, y: 205),
    ),
    Case(
      name: "two clear anchors at one distance",
      first: Point(x: 0, y: -40),
      second: Point(x: 0, y: 40),
    ),
    Case(
      name: "in a wrapping group whose neighbour is near",
      first: Point(x: 90, y: 205),
      second: Point(x: 230, y: 205),
    ),
    Case(name: "in a sized group", first: Point(x: 20, y: 65), second: Point(x: 160, y: 65)),
    Case(
      name: "in a sized group too small for the row",
      first: Point(x: -35, y: 65),
      second: Point(x: 105, y: 65),
    ),
  ]

  /// The frames of the diagram's scene, by name.
  static func frames(in diagram: Diagram) -> [String: Rect] {
    Sample.frames(in: DragSample.scene(of: diagram))
  }

  /// Whether the two points are the same, give or take a millionth of a point.
  static func isClose(
    _ one: Point?,
    _ other: Point,
  ) -> Bool {
    guard let one else {
      return false
    }

    return abs(one.x - other.x) < 0.000_001 && abs(one.y - other.y) < 0.000_001
  }

  @Test(arguments: cases)
  func `the block goes to the first clear spot in order`(placing: Case) throws {
    let (_, after) = try TidySample.tidy(selecting: ["a", "b"], in: placing.diagram())

    let frames = Self.frames(in: after)
    #expect(
      Self.isClose(frames["a"]?.origin, placing.first),
      "a at \(String(describing: frames["a"]))",
    )
    #expect(
      Self.isClose(frames["b"]?.origin, placing.second),
      "b at \(String(describing: frames["b"]))",
    )
  }

  @Test
  func `in the owner's case the row keeps the box gap from the group, its box and the note`(
  ) throws {
    let diagram = try Self.cases[1].diagram()

    let (_, after) = try TidySample.tidy(selecting: ["a", "b"], in: diagram)

    let scene = DragSample.scene(of: after)
    let frames = Sample.frames(in: scene)
    let card = try DragSample.card(of: "note-1", in: scene)
    for name in ["a", "b"] {
      let frame = try #require(frames[name])
      for other in try [#require(frames["edge"]), #require(frames["gateway"]), card] {
        #expect(TidyRoomSample.gap(between: frame, and: other) >= 39.5, "\(name) by \(other)")
      }
    }
  }

  @Test
  func `a wrapping group grown round its tidied children keeps the gap to its neighbour`(
  ) throws {
    let diagram = try Self.cases[8].diagram()

    let (_, after) = try TidySample.tidy(selecting: ["a", "b"], in: diagram)

    let frames = Self.frames(in: after)
    let group = try #require(frames["g"])
    let neighbour = try #require(frames["n"])
    #expect(TidyRoomSample.gap(between: group, and: neighbour) >= 39.5)
    #expect(after.shapes.first { $0.id.rawValue == "a" }?.container?.rawValue == "g")
  }

  @Test
  func `with every anchor blocked the room search's spot is used, and it is clear`() throws {
    let diagram = try TidyRoomSample.pair(
      .right,
      others: [
        TidyRoomSample.box("o", x: 40, y: 205),
        TidyRoomSample.box("p", x: 390, y: 205),
      ],
    )

    let (_, after) = try TidySample.tidy(selecting: ["a", "b"], in: diagram)

    let frames = Self.frames(in: after)
    let first = try #require(frames["a"])
    let second = try #require(frames["b"])
    #expect(second.minX - first.minX == 140)
    #expect(second.minY == first.minY)
    for name in ["o", "p"] {
      let other = try #require(frames[name])
      #expect(TidyRoomSample.gap(between: first, and: other) >= 39.5, "a by \(name)")
      #expect(TidyRoomSample.gap(between: second, and: other) >= 39.5, "b by \(name)")
    }
  }

  @Test(arguments: [0, 1, 2])
  func `tidied once, at fractional places, a selection is nothing to tidy again`(
    which: Int,
  ) throws {
    let base = try which == 2
      ? TidyRoomSample.pair(
        .right,
        others: [
          TidyRoomSample.box("o", x: 40, y: 205),
          TidyRoomSample.box("p", x: 390, y: 205),
        ],
      )
      : Self.cases[which].diagram()
    let diagram = try TidyRoomSample.shifted(base, by: 0.37, 0.71)
    let (edits, after) = try TidySample.tidy(selecting: ["a", "b"], in: diagram)
    try #require(!edits.isEmpty)

    let (again, _) = try TidySample.tidy(selecting: ["a", "b"], in: after)

    #expect(again.isEmpty)
  }

  @Test
  func `the middle of a chain laid out and never dragged is nothing to tidy`() throws {
    let names = ["a", "b", "c", "d"]
    let diagram = try Diagram(
      title: "Chain",
      direction: .down,
      shapes: names.map { name in
        try Sample.shape(name, size: Size(width: 100, height: 40))
      },
      connectors: zip(names, names.dropFirst()).map { from, to in
        try Sample.connector("\(from)--\(to)", from: from, to: to)
      },
      notes: [],
    )

    let (edits, _) = try TidySample.tidy(selecting: ["b", "c"], in: diagram)

    #expect(edits.isEmpty)
  }
}
