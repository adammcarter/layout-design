import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Distribute: the two outermost items stay, and the others are spaced so the gaps between
/// neighbours' facing edges are equal, in their order along the axis.
struct CanvasSessionDistributingTests {
  /// A diagram to distribute everything in, and along which axis.
  struct Case: Sendable, CustomTestStringConvertible {
    let name: String
    let axis: DistributeAxis
    let make: @Sendable () throws -> Diagram
    let selected: [String]

    var testDescription: String {
      "\(name), \(axis == .horizontal ? "across" : "down")"
    }
  }

  static let cases = [
    Case(
      name: "a row",
      axis: .horizontal,
      make: {
        try ArrangeSample.row([0, 150, 220, 600])
      },
      selected: ["a", "b", "c", "d"],
    ),
    Case(
      name: "a row overlapping at the start",
      axis: .horizontal,
      make: {
        try ArrangeSample.row([0, 50, 60, 600])
      },
      selected: ["a", "b", "c", "d"],
    ),
    Case(
      name: "a row out of list order",
      axis: .horizontal,
      make: {
        try ArrangeSample.row([600, 220, 0, 150])
      },
      selected: ["a", "b", "c", "d"],
    ),
    Case(
      name: "a column",
      axis: .vertical,
      make: {
        try ArrangeSample.column([0, 150, 220, 600])
      },
      selected: ["a", "b", "c", "d"],
    ),
    Case(
      name: "a column overlapping at the start",
      axis: .vertical,
      make: {
        try ArrangeSample.column([0, 30, 35, 600])
      },
      selected: ["a", "b", "c", "d"],
    ),
    Case(
      name: "boxes of three sizes",
      axis: .horizontal,
      make: {
        try ArrangeSample.boxes()
      },
      selected: ["p", "q", "r"],
    ),
    Case(
      name: "boxes of three sizes",
      axis: .vertical,
      make: {
        try ArrangeSample.boxes()
      },
      selected: ["p", "q", "r"],
    ),
  ]

  /// The batch of the distribute with the named items selected, and the diagram once saved.
  static func distribute(
    _ axis: DistributeAxis,
    selecting names: [String],
    in diagram: Diagram,
  ) throws -> (edits: [DiagramEdit], after: Diagram) {
    let edits = try ArrangeSample.session(selecting: names).distribution(
      axis,
      on: DragSample.scene(of: diagram),
      of: diagram,
    )
    return try (edits, diagram.applying(edits))
  }

  /// The named items' frames sorted along the axis: by their start, then the other start.
  static func sorted(
    _ names: [String],
    in places: [String: Rect],
    along axis: DistributeAxis,
  ) throws -> [(name: String, frame: Rect)] {
    try names.map { name in
      try (name, #require(places[name]))
    }.sorted { first, second in
      axis == .horizontal
        ? (first.frame.minX, first.frame.minY, first.name) < (
          second.frame.minX,
          second.frame.minY,
          second.name
        )
        : (first.frame.minY, first.frame.minX, first.name) < (
          second.frame.minY,
          second.frame.minX,
          second.name
        )
    }
  }

  @Test(arguments: cases)
  func `the outermost two stay, the gaps between neighbours are equal, and the order holds`(
    distribute: Case,
  ) throws {
    let diagram = try distribute.make()
    let before = ArrangeSample.places(in: diagram)
    let axis = distribute.axis

    let (edits, after) = try Self.distribute(axis, selecting: distribute.selected, in: diagram)

    #expect(!edits.isEmpty)
    let places = ArrangeSample.places(in: after)
    let was = try Self.sorted(distribute.selected, in: before, along: axis)
    let now = try Self.sorted(distribute.selected, in: places, along: axis)
    #expect(now.map(\.name) == was.map(\.name))
    #expect(now.first?.frame == was.first?.frame)
    #expect(now.last?.frame == was.last?.frame)
    let gaps = zip(now, now.dropFirst()).map { first, second in
      axis == .horizontal
        ? second.frame.minX - first.frame.maxX
        : second.frame.minY - first.frame.maxY
    }
    let gap = try #require(gaps.first)
    for other in gaps {
      #expect(abs(other - gap) < 1e-9, "gaps \(gaps)")
    }
    for name in distribute.selected {
      let wasFrame = try #require(before[name])
      let nowFrame = try #require(places[name])
      #expect(axis == .horizontal ? nowFrame.minY == wasFrame.minY : nowFrame.minX == wasFrame.minX)
    }
  }

  @Test
  func `a row of four 100 wide from 0 to 700 puts the middle two at 200 and 400`() throws {
    let (_, after) = try Self.distribute(
      .horizontal,
      selecting: ["a", "b", "c", "d"],
      in: ArrangeSample.row([0, 50, 60, 600]),
    )

    let places = ArrangeSample.places(in: after)
    #expect(places["b"]?.minX == 200)
    #expect(places["c"]?.minX == 400)
  }

  @Test
  func `two items starting at the same place keep their order by top, then by id`() throws {
    let (_, after) = try Self.distribute(
      .horizontal,
      selecting: ["a", "b", "c", "d"],
      in: ArrangeSample.row([0, 0, 300, 600]),
    )

    let places = ArrangeSample.places(in: after)
    #expect(places["a"]?.minX == 0)
    #expect(places["b"]?.minX == 200)
    #expect(places["c"]?.minX == 400)
  }

  @Test(arguments: DistributeAxis.allCases)
  func `fewer than three items is nothing`(axis: DistributeAxis) throws {
    let (edits, _) = try Self.distribute(
      axis,
      selecting: ["a", "b"],
      in: ArrangeSample.row([0, 150, 220, 600]),
    )

    #expect(edits.isEmpty)
  }

  @Test
  func `already evenly spaced is nothing to save`() throws {
    let (edits, _) = try Self.distribute(
      .horizontal,
      selecting: ["a", "b", "c", "d"],
      in: ArrangeSample.row([0, 200, 400, 600]),
    )

    #expect(edits.isEmpty)
  }

  @Test
  func `a group is spaced as one, and nothing unselected moves`() throws {
    let diagram = try DragSample.nested()
    let before = ArrangeSample.places(in: diagram)

    let (_, after) = try Self.distribute(
      .horizontal,
      selecting: ["inner", "x", "w", "holder"],
      in: diagram,
    )

    let places = ArrangeSample.places(in: after)
    let holder = try #require(places["holder"])
    let held = try #require(places["z"])
    let wasHolder = try #require(before["holder"])
    let wasHeld = try #require(before["z"])
    #expect(holder != wasHolder)
    #expect(held.minX - holder.minX == wasHeld.minX - wasHolder.minX)
    #expect(places["x"] == before["x"])
    #expect(places["w"] == before["w"])
    #expect(places["y"] == before["y"])
  }
}
