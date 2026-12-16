import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// A new shape held by a group that already has placed shapes, and joined by no connector to
/// anything placed, lands with the group: 40 past the end of the line its shapes run in, centred
/// on the last of them, or at the nearest clear spot beside them, so the group's frame grows by
/// about one shape and takes in nothing outside it. Nothing that has a place moves.
struct DiagramSceneGroupLandingTests {
  private static func frame(
    of id: String,
    in scene: DiagramScene,
  ) throws -> Rect {
    try #require(Sample.frames(in: scene)[id])
  }

  /// A shape 100 wide and 40 high, placed, in the group `g`.
  private static func member(
    _ id: String,
    x: Double,
    y: Double = 0,
  ) throws -> DiagramShape {
    try Sample.shape(id, at: Point(x: x, y: y), size: Size(width: 100, height: 40), container: "g")
  }

  private static var row: [DiagramShape] {
    get throws {
      try [
        Sample.shape("g", form: .frame),
        member("a", x: 0),
        member("b", x: 140),
        member("c", x: 280),
        Sample.box("x", x: 0, y: 200),
        Sample.box("far", x: 600),
      ]
    }
  }

  /// Whether the group's frame overlaps none of the named shapes.
  private static func swallowsNothing(
    _ outside: [String],
    in scene: DiagramScene,
  ) throws -> Bool {
    let group = try frame(of: "g", in: scene)
    return try outside.allSatisfy { id in
      try !frame(of: id, in: scene).intersects(group)
    }
  }

  @Test
  func `a new shape in a group of three in a row lands 40 past the last, and the frame grows by it`(
  ) throws {
    let before = try Sample.scene(Self.row, connectors: [])
    let scene = try Sample.scene(Self.row + [Sample.shape("n", container: "g")], connectors: [])
    let new = try Self.frame(of: "n", in: scene)
    let grown = try Self.frame(of: "g", in: scene)
    let group = try Self.frame(of: "g", in: before)

    #expect(new == Rect(x: 420, y: -2, width: 120, height: 44))
    #expect(grown.size.width - group.size.width == new.size.width + 40)
    #expect(try Self.swallowsNothing(["x", "far"], in: scene))
  }

  @Test
  func `a new shape in a group in a column lands 40 under the last`() throws {
    let scene = try Sample.scene(
      [
        Sample.shape("g", form: .frame),
        Self.member("a", x: 0),
        Self.member("b", x: 0, y: 80),
        Self.member("c", x: 0, y: 160),
        Sample.box("x", x: 200, y: 0),
        Sample.shape("n", container: "g"),
      ],
      connectors: [],
    )

    #expect(try Self.frame(of: "n", in: scene).origin == Point(x: -10, y: 240))
    #expect(try Self.swallowsNothing(["x"], in: scene))
  }

  @Test
  func `a shape on the spot sends the new one to the nearest clear spot by its group`() throws {
    let scene = try Sample.scene(
      Self.row + [Sample.box("blocker", x: 420), Sample.shape("n", container: "g")],
      connectors: [],
    )
    let new = try Self.frame(of: "n", in: scene)
    let members = try ["a", "b", "c"].map { id in
      try Self.frame(of: id, in: scene)
    }
    let others = try ["a", "b", "c", "x", "far", "blocker"].map { id in
      try Self.frame(of: id, in: scene)
    }

    #expect(new.origin != Point(x: 420, y: -2))
    #expect(others.allSatisfy { other in
      DiagramSceneNewShapesTests.gap(new, other) >= 40
    })
    #expect(members.contains { member in
      DiagramSceneNewShapesTests.gap(new, member) <= 160
    })
    #expect(try Self.swallowsNothing(["x", "far", "blocker"], in: scene))
  }

  @Test
  func `two new shapes in one group land one after the other along its line`() throws {
    let shapes = try Self.row.filter { $0.id.rawValue != "far" } + [
      Sample.box("far", x: 900),
      Sample.shape("n1", container: "g"),
      Sample.shape("n2", container: "g"),
    ]
    let scene = try Sample.scene(shapes, connectors: [])

    #expect(try Self.frame(of: "n1", in: scene).origin == Point(x: 420, y: -2))
    #expect(try Self.frame(of: "n2", in: scene).origin == Point(x: 580, y: -2))
    #expect(try Self.swallowsNothing(["x", "far"], in: scene))
  }

  @Test
  func `a new shape lands by its group after the person has dragged one of its shapes`(
  ) throws {
    let scene = try Sample.scene(
      [
        Sample.shape("g", form: .frame),
        Self.member("a", x: 0),
        Self.member("b", x: 140),
        Self.member("c", x: 300, y: 150),
        Sample.box("x", x: 0, y: 300),
        Sample.box("far", x: 700),
        Sample.shape("n", container: "g"),
      ],
      connectors: [],
    )

    #expect(try Self.frame(of: "n", in: scene).origin == Point(x: 440, y: 148))
    #expect(try Self.swallowsNothing(["x", "far"], in: scene))
  }

  @Test
  func `a group laid out once takes a shape added from outside in with it, swallowing nothing`(
  ) throws {
    let shapes = try [
      Sample.shape("g", form: .frame),
      Sample.shape("a", container: "g"),
      Sample.shape("b", container: "g"),
      Sample.shape("c", container: "g"),
      Sample.shape("x"),
      Sample.shape("y"),
    ]
    let base = try Diagram(
      title: "Sample",
      direction: .down,
      shapes: shapes,
      connectors: [Sample.connector("x--y", from: "x", to: "y")],
      notes: [],
    )
    let first = try base.applyingFromOutside([], measurer: FixedWidthMeasurer())
    let second = try first.applyingFromOutside(
      [.addShape(Sample.shape("n", container: "g"))],
      measurer: FixedWidthMeasurer(),
    )

    let before = DiagramScene(diagram: first, measurer: FixedWidthMeasurer())
    let scene = DiagramScene(diagram: second, measurer: FixedWidthMeasurer())
    let new = try Self.frame(of: "n", in: scene)
    let members = try ["a", "b", "c"].map { id in
      try Self.frame(of: id, in: scene)
    }

    #expect(try ["a", "b", "c", "x", "y"].allSatisfy { id in
      try Self.frame(of: id, in: scene) == Self.frame(of: id, in: before)
    })
    #expect(members.contains { member in
      DiagramSceneNewShapesTests.gap(new, member) <= 40
    })
    #expect(try Self.swallowsNothing(["x", "y"], in: scene))
  }

  @Test
  func `a new shape with no group still goes past the drawing`() throws {
    let scene = try Sample.scene(Self.row + [Sample.shape("n")], connectors: [])

    #expect(try Self.frame(of: "n", in: scene).origin == Point(x: 740, y: -40))
  }

  @Test
  func `a new shape in a group with nothing placed still goes past the drawing`() throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 0), Sample.shape("g", form: .frame), Sample.shape("n", container: "g")],
      connectors: [],
    )

    #expect(try Self.frame(of: "n", in: scene).origin == Point(x: 140, y: 0))
  }
}
