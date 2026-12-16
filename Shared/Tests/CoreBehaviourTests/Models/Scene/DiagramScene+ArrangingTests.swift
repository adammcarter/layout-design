import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct DiagramSceneArrangingTests {
  private static func chain() throws -> [DiagramConnector] {
    try [
      Sample.connector("first", from: "a", to: "b"),
      Sample.connector("second", from: "b", to: "c"),
    ]
  }

  @Test(
    arguments: zip(
      [FlowDirection.down, .right],
      [[Point(x: 0, y: 84), Point(x: 0, y: 168)], [Point(x: 160, y: 0), Point(x: 320, y: 0)]],
    ),
  )
  func `shapes with no place are arranged in ranks along the diagram's flow`(
    direction: FlowDirection,
    origins: [Point],
  ) throws {
    let shapes = try [Sample.shape("a"), Sample.shape("b"), Sample.shape("c")]

    let scene = try Sample.scene(shapes, connectors: Self.chain(), direction: direction)

    let frames = Sample.frames(in: scene)
    #expect(frames["a"] == Rect(x: 0, y: 0, width: 120, height: 44))
    #expect(frames["b"]?.origin == origins[0])
    #expect(frames["c"]?.origin == origins[1])
  }

  @Test
  func `the order of the shapes does not decide the ranks: the connectors do`() throws {
    let shapes = try [Sample.shape("c"), Sample.shape("b"), Sample.shape("a")]

    let scene = try Sample.scene(shapes, connectors: Self.chain())

    let frames = Sample.frames(in: scene)
    #expect(frames["a"]?.minY == 0)
    #expect(frames["b"]?.minY == 84)
    #expect(frames["c"]?.minY == 168)
  }

  @Test(arguments: [("", "", 84.0), ("abc", "", 93.0), ("abc", "de", 107.0), ("", "de", 92.0)])
  func `a connector's label gets its own height between its two shapes, and 16 clear each side`(
    label: String,
    subtitle: String,
    top: Double,
  ) throws {
    let shapes = try [Sample.shape("a"), Sample.shape("b")]
    let connector = try Sample.connector(
      "line",
      from: "a",
      to: "b",
      label: label,
      subtitle: subtitle,
    )

    let scene = try Sample.scene(shapes, connectors: [connector])

    #expect(Sample.frames(in: scene)["b"]?.minY == top)
  }

  @Test
  func `a label's width is the room it gets when the diagram flows right`() throws {
    let shapes = try [Sample.shape("a"), Sample.shape("b")]
    let connector = try Sample.connector("line", from: "a", to: "b", label: "abc")

    let scene = try Sample.scene(shapes, connectors: [connector], direction: .right)

    #expect(Sample.frames(in: scene)["b"]?.minX == 120.0 + 21 + 14 + 32)
  }

  @Test
  func `an arranged shape keeps the size it was given, and one without keeps its text's`() throws {
    let shapes = try [
      Sample.shape("a", size: Size(width: 200, height: 100)),
      Sample.shape("b", form: .ellipse),
    ]
    let connector = try Sample.connector("line", from: "a", to: "b")

    let scene = try Sample.scene(shapes, connectors: [connector])

    let frames = Sample.frames(in: scene)
    #expect(frames["a"] == Rect(x: 0, y: 0, width: 200, height: 100))
    #expect(frames["b"] == Rect(x: 40, y: 140, width: 120, height: 64))
  }

  @Test
  func `a connector from a shape to itself moves nothing`() throws {
    let shapes = try [Sample.shape("a"), Sample.shape("b"), Sample.shape("c")]
    let loop = try Sample.connector("loop", from: "b", to: "b", label: "abc")

    let plain = try Sample.scene(shapes, connectors: Self.chain())
    let looped = try Sample.scene(shapes, connectors: Self.chain() + [loop])

    #expect(Sample.frames(in: looped) == Sample.frames(in: plain))
  }

  @Test
  func `shapes with no place and no connectors are packed from the origin, 64 apart`() throws {
    let scene = try Sample.scene([
      Sample.shape("a"),
      Sample.shape("b", size: Size(width: 80, height: 40)),
    ])

    let frames = Sample.frames(in: scene)
    #expect(frames["a"] == Rect(x: 0, y: 0, width: 120, height: 44))
    #expect(frames["b"] == Rect(x: 0, y: 108, width: 80, height: 40))
  }

  @Test
  func `one shape with a place sends shapes joined to nothing placed past the drawing`() throws {
    let shapes = try [
      Sample.shape("a"),
      Sample.shape("b"),
      Sample.shape("placed", at: Point(x: 10, y: 20), size: Size(width: 100, height: 50)),
    ]
    let connector = try Sample.connector("line", from: "a", to: "b")

    let scene = try Sample.scene(shapes, connectors: [connector])

    let frames = Sample.frames(in: scene)
    #expect(frames["a"] == Rect(x: 150, y: 20, width: 120, height: 44))
    #expect(frames["b"] == Rect(x: 150, y: 104, width: 120, height: 44))
  }

  @Test
  func `a placed frame keeps every shape without a place from being arranged`() throws {
    let shapes = try [
      Sample.shape("a"),
      Sample.shape("b"),
      Sample.shape(
        "group",
        form: .frame,
        at: Point(x: 0, y: 300),
        size: Size(width: 50, height: 50),
      ),
    ]
    let connector = try Sample.connector("line", from: "a", to: "b")

    let scene = try Sample.scene(shapes, connectors: [connector])

    let frames = Sample.frames(in: scene)
    #expect(frames["a"]?.origin == Point(x: 90, y: 300))
    #expect(frames["b"]?.origin == Point(x: 90, y: 384))
  }

  /// Only a frame that holds shapes and has a size keeps the shapes parked.
  @Test(
    arguments: [
      (Size?.none, false),
      (Size(width: 300, height: 150), false),
      (Size?.none, true),
    ] as [(Size?, Bool)],
  )
  func `a frame with no place leaves the shapes arranged unless it is sized and holds some`(
    size: Size?,
    holdsShape: Bool,
  ) throws {
    var shapes = try [
      Sample.shape("a"),
      Sample.shape("b"),
      Sample.shape("group", form: .frame, size: size),
    ]
    if holdsShape {
      try shapes.append(Sample.shape("c", container: "group"))
    }
    let connector = try Sample.connector("line", from: "a", to: "b")

    let scene = try Sample.scene(shapes, connectors: [connector])

    let frames = Sample.frames(in: scene)
    let first = try #require(frames["a"])
    #expect(frames["b"]?.origin == Point(x: first.minX, y: first.maxY + 40))
  }
}
