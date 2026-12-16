import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// New shapes that land together with no connector to place them by land as a block of rows:
/// as many columns as the square root of their number, rounded up, in the diagram's order left
/// to right then down, each column as wide as its widest shape and each row as tall as its
/// tallest, 40 apart. The block's first shape goes where a lone new shape goes: with its group,
/// else past the drawing. One shape alone lands as before, shapes with connectors land by their
/// neighbours as before, and nothing that has a place moves.
struct DiagramSceneBlockLandingTests {
  enum Placement: CaseIterable, Sendable {
    /// In the group `g`, which holds placed shapes.
    case inGroup
    /// In no group.
    case noGroup
    /// In a new frame `h`, which holds nothing placed.
    case newFrame
  }

  /// How many new shapes land, and the columns and rows of the block they land in.
  struct Block: Sendable, CustomTestStringConvertible {
    let count: Int
    let columns: Int
    let rows: Int

    var testDescription: String {
      "\(count) as \(columns) by \(rows)"
    }
  }

  private static let placedIdentifiers = ["a", "b", "c", "x", "far"]

  /// A group `g` of three placed shapes in a row, a shape `x` well under them and a shape
  /// `far` well to their right.
  private static var placed: [DiagramShape] {
    get throws {
      try [
        Sample.shape("g", form: .frame),
        member("a", x: 0),
        member("b", x: 140),
        member("c", x: 280),
        Sample.box("x", x: 0, y: 1200),
        Sample.box("far", x: 2400),
      ]
    }
  }

  private static func member(
    _ id: String,
    x: Double,
  ) throws -> DiagramShape {
    try Sample.shape(id, at: Point(x: x, y: 0), size: Size(width: 100, height: 40), container: "g")
  }

  private static func names(_ count: Int) -> [String] {
    (0 ..< count).map { index in
      "n\(index)"
    }
  }

  private static func new(
    _ count: Int,
    _ placement: Placement,
  ) throws -> [DiagramShape] {
    let container: String? = switch placement {
    case .inGroup: "g"
    case .noGroup: nil
    case .newFrame: "h"
    }
    let frame = try placement == .newFrame ? [Sample.shape("h", form: .frame)] : []
    return try frame + names(count).map { name in
      try Sample.shape(name, container: container)
    }
  }

  private static func frames(
    of ids: [String],
    in scene: DiagramScene,
  ) throws -> [Rect] {
    let frames = Sample.frames(in: scene)
    return try ids.map { id in
      try #require(frames[id])
    }
  }

  /// The number of distinct values, as columns or rows of a grid.
  private static func distinct(_ values: [Double]) -> [Double] {
    Array(Set(values)).sorted()
  }

  private static func keepsApart(
    _ first: Rect,
    _ second: Rect,
  ) -> Bool {
    DiagramSceneNewShapesTests.gap(first, second) >= 40 - 0.5
  }

  @Test(
    arguments: [(1, 1, 1), (2, 2, 1), (3, 2, 2), (4, 2, 2), (5, 3, 2), (25, 5, 5), (26, 6, 5)]
      .map(Block.init),
    Placement.allCases,
  )
  func `new unjoined shapes land as a block of rows, in order, clear of each other and all else`(
    expected: Block,
    placement: Placement,
  ) throws {
    for direction in [FlowDirection.down, .right] {
      let before = try Sample.scene(Self.placed, connectors: [], direction: direction)
      let scene = try Sample.scene(
        Self.placed + Self.new(expected.count, placement),
        connectors: [],
        direction: direction,
      )
      let new = try Self.frames(of: Self.names(expected.count), in: scene)
      let placed = try Self.frames(of: Self.placedIdentifiers, in: scene)
      let columns = Self.distinct(new.map(\.minX))
      let rows = Self.distinct(new.map(\.minY))
      let walls = placement == .inGroup ? placed : try placed + Self.frames(of: ["g"], in: scene)

      try #require(columns.count == expected.columns, "\(direction)")
      try #require(rows.count == expected.rows, "\(direction)")
      #expect(new.enumerated().allSatisfy { index, frame in
        frame.minX == columns[index % expected.columns]
          && frame.minY == rows[index / expected.columns]
      }, "reading order, \(direction)")
      #expect(new.indices.allSatisfy { first in
        new.indices.allSatisfy { second in
          first == second || Self.keepsApart(new[first], new[second])
        }
      }, "new shapes apart, \(direction)")
      #expect(new.allSatisfy { frame in
        walls.allSatisfy { wall in
          Self.keepsApart(frame, wall)
        }
      }, "clear of what was there, \(direction)")
      #expect(try placed == Self.frames(of: Self.placedIdentifiers, in: before), "\(direction)")
    }
  }

  @Test(arguments: [2, 3, 4, 5, 25, 26])
  func `a group's block starts where a lone new shape lands, and the frame takes in nothing else`(
    count: Int,
  ) throws {
    let scene = try Sample.scene(Self.placed + Self.new(count, .inGroup), connectors: [])
    let first = try #require(Self.frames(of: ["n0"], in: scene).first)
    let group = try #require(Self.frames(of: ["g"], in: scene).first)
    let outside = try Self.frames(of: ["x", "far"], in: scene)

    #expect(first.origin == Point(x: 420, y: -2))
    #expect(outside.allSatisfy { frame in
      !frame.intersects(group)
    })
  }

  @Test(
    arguments: zip(
      Placement.allCases + Placement.allCases,
      [FlowDirection.down, .down, .down, .right, .right, .right],
    ),
  )
  func `one new shape alone lands where it always has`(
    placement: Placement,
    direction: FlowDirection,
  ) throws {
    let expected = switch (placement, direction) {
    case (.inGroup, .down): Point(x: 420, y: -2)
    case (.inGroup, .right): Point(x: 420, y: -2)
    case (.noGroup, .down), (.newFrame, .down): Point(x: 2540, y: -40)
    case (.noGroup, .right), (.newFrame, .right): Point(x: -16, y: 1280)
    }

    let scene = try Sample.scene(
      Self.placed + Self.new(1, placement),
      connectors: [],
      direction: direction,
    )

    #expect(try Self.frames(of: ["n0"], in: scene).first?.origin == expected)
  }

  @Test(arguments: [1, 2, 5, 25])
  func `a new shape joined to a placed one lands by it as before, whatever lands in a block`(
    count: Int,
  ) throws {
    let joined = try [Sample.shape("joined")]
    let connectors = try [Sample.connector("line", from: "a", to: "joined")]
    let alone = try Sample.scene(Self.placed + joined, connectors: connectors)
    let scene = try Sample.scene(
      Self.placed + joined + Self.new(count, .noGroup),
      connectors: connectors,
    )

    #expect(try Self.frames(of: ["joined"], in: scene) == Self.frames(of: ["joined"], in: alone))
  }

  /// The block's cells: `n1` taller than the rest makes the first row tall, and `n2` wider
  /// than the rest makes the first column wide.
  @Test
  func `shapes of different sizes land in a block that no two of them overlap`() throws {
    let new = try [
      Sample.shape("n0"),
      Sample.shape("n1", subtitle: Sample.text(count: 30)),
      Sample.shape("n2", title: Sample.text(count: 60)),
      Sample.shape("n3"),
    ]
    let scene = try Sample.scene(Self.placed + new, connectors: [])
    let frames = try Self.frames(of: Self.names(4), in: scene)

    #expect(frames[2].size.width > frames[0].size.width)
    #expect(frames[1].size.height > frames[0].size.height)
    #expect(frames.indices.allSatisfy { first in
      frames.indices.allSatisfy { second in
        first == second || Self.keepsApart(frames[first], frames[second])
      }
    })
    #expect(frames[1].minX > frames[0].maxX && frames[3].minX > frames[2].maxX)
    #expect(frames[2].minY > frames[0].maxY && frames[3].minY > frames[1].maxY)
  }

  @Test
  func `a crowded group's block still lands clear, its frame over nothing else`(
  ) throws {
    let crowded = try [
      Sample.shape("g", form: .frame),
      Self.member("a", x: 0),
      Self.member("b", x: 140),
      Self.member("c", x: 280),
      Sample.box("x", x: 0, y: 200),
      Sample.box("far", x: 600),
    ]
    let scene = try Sample.scene(crowded + Self.new(25, .inGroup), connectors: [])
    let new = try Self.frames(of: Self.names(25), in: scene)
    let placed = try Self.frames(of: Self.placedIdentifiers, in: scene)
    let group = try #require(Self.frames(of: ["g"], in: scene).first)
    let outside = try Self.frames(of: ["x", "far"], in: scene)

    #expect(new.allSatisfy { frame in
      placed.allSatisfy { wall in
        Self.keepsApart(frame, wall)
      }
    })
    #expect(outside.allSatisfy { frame in
      !frame.intersects(group)
    })
  }

  @Test
  func `new shapes in a group and new shapes in none land as two blocks, the group over neither`(
  ) throws {
    let grouped = try Self.new(4, .inGroup)
    let loose = try ["m0", "m1", "m2", "m3"].map { name in
      try Sample.shape(name)
    }
    let scene = try Sample.scene(Self.placed + grouped + loose, connectors: [])
    let inGroup = try Self.frames(of: Self.names(4), in: scene)
    let inNone = try Self.frames(of: ["m0", "m1", "m2", "m3"], in: scene)
    let group = try #require(Self.frames(of: ["g"], in: scene).first)

    #expect(Self.distinct(inGroup.map(\.minX)).count == 2)
    #expect(Self.distinct(inNone.map(\.minX)).count == 2)
    #expect(inNone.allSatisfy { frame in
      !frame.intersects(group)
    })
  }

  @Test
  func `a block an agent added keeps its place when it adds one more`() throws {
    let base = try Diagram(
      title: "Sample",
      direction: .down,
      shapes: Self.placed,
      connectors: [],
      notes: [],
    )
    let first = try base.applyingFromOutside(
      Self.new(25, .noGroup).map(DiagramEdit.addShape),
      measurer: FixedWidthMeasurer(),
    )
    let second = try first.applyingFromOutside(
      [.addShape(Sample.shape("late"))],
      measurer: FixedWidthMeasurer(),
    )

    let before = DiagramScene(diagram: first, measurer: FixedWidthMeasurer())
    let after = DiagramScene(diagram: second, measurer: FixedWidthMeasurer())

    let landed = try Self.frames(of: Self.names(25), in: after)

    #expect(try landed == Self.frames(of: Self.names(25), in: before))
    #expect(Self.distinct(landed.map(\.minX)).count == 5)
  }
}
