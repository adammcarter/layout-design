import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// New shapes that no connector joins to anything placed, new shapes inside frames, and the
/// bad and big inputs.
struct DiagramSceneNewShapesEdgesTests {
  private static func frame(
    of id: String,
    in scene: DiagramScene,
  ) throws -> Rect {
    try #require(Sample.frames(in: scene)[id])
  }

  @Test(
    arguments: zip(
      [FlowDirection.down, .right],
      [
        [Point(x: 340, y: 0), Point(x: 340, y: 84)],
        [Point(x: 0, y: 180), Point(x: 160, y: 180)],
      ],
    ),
  )
  func `new shapes joined to nothing placed go one after another past the drawing, 40 out`(
    direction: FlowDirection,
    origins: [Point],
  ) throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 0), Sample.shape("first"), Sample.box("b", x: 200, y: 100)]
        + [Sample.shape("second")],
      connectors: [Sample.connector("line", from: "first", to: "second")],
      direction: direction,
    )

    #expect(try Self.frame(of: "first", in: scene).origin == origins[0])
    #expect(try Self.frame(of: "second", in: scene).origin == origins[1])
  }

  @Test
  func `shapes that land by a neighbour land first, and the drawing they join is gone past`(
  ) throws {
    let scene = try Sample.scene(
      [Sample.shape("lone"), Sample.box("a", x: 0), Sample.shape("joined")],
      connectors: [Sample.connector("line", from: "a", to: "joined")],
    )

    #expect(try Self.frame(of: "joined", in: scene).origin == Point(x: -10, y: 80))
    #expect(try Self.frame(of: "lone", in: scene).origin == Point(x: 150, y: 0))
  }

  @Test
  func `a new shape's own sized frame is no wall to it, and keeps its size; another's is a wall`(
  ) throws {
    let group = Rect(x: -100, y: -100, width: 500, height: 500)
    let scene = try Sample.scene(
      [
        Sample.shape("group", form: .frame, at: group.origin, size: group.size),
        Sample.shape("a", at: .zero, size: Size(width: 100, height: 40), container: "group"),
        Sample.shape("inside", container: "group"),
        Sample.shape("outside"),
      ],
      connectors: [
        Sample.connector("in", from: "a", to: "inside"),
        Sample.connector("out", from: "a", to: "outside"),
      ],
    )

    #expect(try Self.frame(of: "inside", in: scene).origin == Point(x: -10, y: 80))
    #expect(try Self.frame(of: "group", in: scene) == group)
    #expect(try !Self.frame(of: "outside", in: scene).intersects(group))
  }

  @Test
  func `a frame that wraps its shapes grows round a new one`() throws {
    let scene = try Sample.scene(
      [
        Sample.shape("group", form: .frame),
        Sample.shape("a", at: .zero, size: Size(width: 100, height: 40), container: "group"),
        Sample.shape("new", container: "group"),
      ],
      connectors: [Sample.connector("line", from: "a", to: "new")],
    )

    #expect(try Self.frame(of: "new", in: scene).origin == Point(x: -10, y: 80))
    #expect(try Self.frame(of: "group", in: scene) == Rect(x: -26, y: -40, width: 152, height: 180))
  }

  @Test
  func `a frame that grew round a new shape is a wall, as grown, to the new shapes after it`(
  ) throws {
    let scene = try Sample.scene(
      [
        Sample.shape("group", form: .frame),
        Sample.shape("a", at: .zero, size: Size(width: 100, height: 40), container: "group"),
        Sample.box("b", x: -10, y: 250),
        Sample.shape("inside", container: "group"),
        Sample.shape("outside"),
      ],
      connectors: [
        Sample.connector("in", from: "a", to: "inside"),
        Sample.connector("out", from: "outside", to: "b"),
      ],
    )
    let group = try Self.frame(of: "group", in: scene)
    let outside = try Self.frame(of: "outside", in: scene)

    #expect(group.maxY == 140)
    #expect(DiagramSceneNewShapesTests.gap(outside, group) >= 40)
  }

  @Test
  func `the same diagram gives the same places every time`() throws {
    let shapes = try [
      Sample.box("a", x: 0),
      Sample.box("b", x: -10, y: 80),
      Sample.shape("first"),
      Sample.shape("second"),
      Sample.shape("lone"),
    ]
    let connectors = try [
      Sample.connector("one", from: "a", to: "first"),
      Sample.connector("two", from: "first", to: "second"),
    ]

    let first = try Sample.frames(in: Sample.scene(shapes, connectors: connectors))
    let second = try Sample.frames(in: Sample.scene(shapes, connectors: connectors))

    #expect(first == second)
  }

  @Test
  func `a new shape with no text lands like any other`() throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 0), Sample.shape("new", title: "")],
      connectors: [Sample.connector("line", from: "a", to: "new")],
    )

    #expect(try Self.frame(of: "new", in: scene) == Rect(x: -10, y: 80, width: 120, height: 44))
  }

  @Test
  func `a chain of 200 new shapes lands one after another along the flow`() throws {
    let names = (0 ..< 200).map { index in
      "n\(index)"
    }
    let connectors = try zip(["a"] + names, names).map { from, to in
      try Sample.connector("\(from)-\(to)", from: from, to: to)
    }

    let scene = try Sample.scene(
      [Sample.box("a", x: 0)] + names.map { name in
        try Sample.shape(name)
      },
      connectors: connectors,
    )

    let frames = Sample.frames(in: scene)
    #expect(frames["a"] == Rect(x: 0, y: 0, width: 100, height: 40))
    #expect(names.enumerated().allSatisfy { index, name in
      frames[name]?.origin == Point(x: -10, y: 80 + 84 * Double(index))
    })
  }

  @Test(arguments: [20, 50])
  func `new shapes with no room beside their neighbour go past the drawing, over no shape`(
    count: Int,
  ) throws {
    let names = (0 ..< count).map { index in
      "n\(index)"
    }
    let connectors = try names.map { name in
      try Sample.connector("a-\(name)", from: "a", to: name)
    }

    let scene = try Sample.scene(
      [Sample.box("a", x: 0)] + names.map { name in
        try Sample.shape(name)
      },
      connectors: connectors,
    )

    let frames = scene.shapes.map(\.frame)
    #expect(Sample.frames(in: scene)["a"] == Rect(x: 0, y: 0, width: 100, height: 40))
    #expect(frames.count == count + 1)
    #expect(frames.indices.allSatisfy { first in
      frames.indices.allSatisfy { second in
        first == second || !frames[first].intersects(frames[second])
      }
    })
  }

  @Test
  func `a shape going past the drawing moves on along the edge past what landed there`(
  ) throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 0), Sample.shape("first"), Sample.shape("after"), Sample.shape("lone")],
      connectors: [Sample.connector("line", from: "first", to: "after")],
    )

    #expect(try Self.frame(of: "first", in: scene).origin == Point(x: 140, y: 0))
    #expect(try Self.frame(of: "after", in: scene).origin == Point(x: 140, y: 84))
    #expect(try Self.frame(of: "lone", in: scene).origin == Point(x: 140, y: 168))
  }

  @Test
  func `a new shape joined only to new ones goes past the drawing, and they land beside it`(
  ) throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 0), Sample.shape("first"), Sample.shape("before")],
      connectors: [Sample.connector("line", from: "before", to: "first")],
    )

    #expect(try Self.frame(of: "first", in: scene).origin == Point(x: 140, y: 0))
    #expect(try Self.frame(of: "before", in: scene).origin == Point(x: 140, y: -84))
  }
}
