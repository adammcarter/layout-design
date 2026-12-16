import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// A shape with no place, in a diagram where some shape has one, lands beside its neighbour:
/// 40 past it along the flow, or 40 before it when the connector runs to the neighbour,
/// centred on it across the flow, unless that spot covers a shape or comes nearer than 40 to
/// one. Nothing that has a place moves.
struct DiagramSceneNewShapesTests {
  private static func frame(
    of id: String,
    in scene: DiagramScene,
  ) throws -> Rect {
    try #require(Sample.frames(in: scene)[id])
  }

  /// The gap between two rectangles, the wider of across and down; below 0 when they overlap.
  static func gap(
    _ first: Rect,
    _ second: Rect,
  ) -> Double {
    max(
      max(first.minX - second.maxX, second.minX - first.maxX),
      max(first.minY - second.maxY, second.minY - first.maxY),
    )
  }

  @Test(
    arguments: zip(
      [FlowDirection.down, .down, .right, .right],
      [
        (true, Point(x: -10, y: 80)),
        (false, Point(x: -10, y: -84)),
        (true, Point(x: 140, y: -2)),
        (false, Point(x: -160, y: -2)),
      ],
    ),
  )
  func `a new shape lands 40 past its neighbour along the flow, or before it when joined to it`(
    direction: FlowDirection,
    expected: (Bool, Point),
  ) throws {
    let (isFromNeighbour, origin) = expected
    let ends = isFromNeighbour ? ("a", "new") : ("new", "a")
    let connector = try Sample.connector("line", from: ends.0, to: ends.1)

    let scene = try Sample.scene(
      [Sample.box("a", x: 0), Sample.shape("new")],
      connectors: [connector],
      direction: direction,
    )

    #expect(try Self.frame(of: "new", in: scene) == Rect(
      origin: origin,
      size: Size(width: 120, height: 44),
    ))
  }

  @Test(arguments: [Point(x: -10, y: 80), Point(x: -10, y: 144)])
  func `a shape on the spot or nearer it than 40 sends the new one beside its neighbour, 40 clear`(
    other: Point,
  ) throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 0), Sample.box("b", x: other.x, y: other.y), Sample.shape("new")],
      connectors: [Sample.connector("line", from: "a", to: "new")],
    )
    let new = try Self.frame(of: "new", in: scene)
    let neighbour = try Self.frame(of: "a", in: scene)
    let other = try Self.frame(of: "b", in: scene)

    #expect(new.origin != Point(x: -10, y: 80))
    #expect(Self.gap(new, other) >= 40)
    #expect(Self.gap(new, neighbour) >= 40)
    #expect(Self.gap(new, neighbour) <= 160)
  }

  @Test
  func `two new shapes on one neighbour do not land on each other`() throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 0), Sample.shape("first"), Sample.shape("second")],
      connectors: [
        Sample.connector("one", from: "a", to: "first"),
        Sample.connector("two", from: "a", to: "second"),
      ],
    )
    let first = try Self.frame(of: "first", in: scene)
    let second = try Self.frame(of: "second", in: scene)
    let neighbour = try Self.frame(of: "a", in: scene)

    #expect(first.origin == Point(x: -10, y: 80))
    #expect(Self.gap(first, second) >= 40)
    #expect(Self.gap(second, neighbour) >= 40)
  }

  @Test
  func `a chain of new shapes lands in order from the placed one, whatever the shapes' order`(
  ) throws {
    let scene = try Sample.scene(
      [Sample.shape("last"), Sample.shape("middle"), Sample.box("a", x: 0)],
      connectors: [
        Sample.connector("second", from: "middle", to: "last"),
        Sample.connector("first", from: "a", to: "middle"),
      ],
    )

    #expect(try Self.frame(of: "middle", in: scene).origin == Point(x: -10, y: 80))
    #expect(try Self.frame(of: "last", in: scene).origin == Point(x: -10, y: 164))
  }

  @Test
  func `the first connector in the diagram's order to a placed shape picks the neighbour`(
  ) throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 0), Sample.box("b", x: 400), Sample.shape("new")],
      connectors: [
        Sample.connector("first", from: "b", to: "new"),
        Sample.connector("second", from: "a", to: "new"),
      ],
    )

    #expect(try Self.frame(of: "new", in: scene).origin == Point(x: 390, y: 80))
  }

  @Test
  func `nothing that has a place moves, and no size changes`() throws {
    let placed = try [
      Sample.box("a", x: 0),
      Sample.box("b", x: 300),
      Sample.box("c", x: 0, y: 200),
      Sample.shape(
        "group",
        form: .frame,
        at: Point(x: 500, y: 0),
        size: Size(width: 200, height: 150),
      ),
      Sample.shape(
        "d",
        at: Point(x: 520, y: 60),
        size: Size(width: 100, height: 40),
        container: "group",
      ),
    ]
    let joins = try [Sample.connector("ac", from: "a", to: "c")]
    let new = try [Sample.shape("n1"), Sample.shape("n2", container: "group"), Sample.shape("n3")]
    let newJoins = try [
      Sample.connector("an1", from: "a", to: "n1"),
      Sample.connector("dn2", from: "d", to: "n2"),
    ]

    let before = try Sample.frames(in: Sample.scene(placed, connectors: joins))
    let after = try Sample.frames(in: Sample.scene(placed + new, connectors: joins + newJoins))

    #expect(after.filter { before[$0.key] != nil } == before)
  }

  /// The room arranging leaves between two layers for the label is read off an arranged
  /// diagram of the same two shapes and connector.
  @Test(arguments: [FlowDirection.down, .right])
  func `a labelled connector's new shape sits out by the label's room, the label between the boxes`(
    direction: FlowDirection,
  ) throws {
    let labelled = try Sample.connector("line", from: "a", to: "new", label: "abc")
    let shapes = try [Sample.box("a", x: 0), Sample.shape("new")]
    let isDown = direction == .down

    let scene = try Sample.scene(shapes, connectors: [labelled], direction: direction)
    let plain = try Sample.scene(
      shapes,
      connectors: [Sample.connector("line", from: "a", to: "new")],
      direction: direction,
    )
    let arranged = try Sample.scene(
      [Sample.shape("a"), Sample.shape("new")],
      connectors: [labelled],
      direction: direction,
    )

    let neighbour = try Self.frame(of: "a", in: scene)
    let new = try Self.frame(of: "new", in: scene)
    let plainNew = try Self.frame(of: "new", in: plain)
    let arrangedGap = try isDown
      ? Self.frame(of: "new", in: arranged).minY - Self.frame(of: "a", in: arranged).maxY
      : Self.frame(of: "new", in: arranged).minX - Self.frame(of: "a", in: arranged).maxX
    let label = try #require(scene.connectors.first?.label?.frame)

    #expect(arrangedGap > 40)
    #expect((isDown ? new.minY - plainNew.minY : new.minX - plainNew.minX) == arrangedGap - 40)
    #expect(!label.intersects(neighbour))
    #expect(!label.intersects(new))
    #expect(isDown
      ? label.minY >= neighbour.maxY && label.maxY <= new.minY
      : label.minX >= neighbour.maxX && label.maxX <= new.minX)
  }
}
