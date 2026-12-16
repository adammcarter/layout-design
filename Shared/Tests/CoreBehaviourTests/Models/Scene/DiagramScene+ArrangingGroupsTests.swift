import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Two things joined by one connector: which of them is a frame, and which comes first.
enum FramePairing: CaseIterable, Sendable {
  /// A shape in one frame links to a shape in another.
  case twoFrames

  /// A shape in a frame links to a plain shape outside it.
  case frameThenShape

  /// A plain shape links to a shape in a frame.
  case shapeThenFrame
}

/// The end of a connector that lands on a frame itself rather than on a shape in it.
enum FrameEnd: CaseIterable, Sendable {
  case target
  case source
}

struct DiagramSceneArrangingGroupsTests {
  /// The frame the scene draws round one parked shape that fills the contents.
  private static func wrap(_ contents: Rect) throws -> Rect {
    let scene = try Sample.scene([
      Sample.shape("frame", form: .frame),
      Sample.shape("contents", at: contents.origin, size: contents.size, container: "frame"),
    ])

    return try #require(Sample.frames(in: scene)["frame"])
  }

  /// The union of the frames of the named shapes.
  private static func union(
    of names: [String],
    in frames: [String: Rect],
  ) throws -> Rect {
    var union = try #require(frames[names[0]])
    for name in names.dropFirst() {
      union = try union.union(#require(frames[name]))
    }
    return union
  }

  /// How far along the flow the second rectangle starts after the first ends.
  private static func gap(
    from first: Rect,
    to second: Rect,
    flow: FlowDirection,
  ) -> Double {
    flow == .down ? second.minY - first.maxY : second.minX - first.maxX
  }

  private static func lies(
    _ inner: Rect,
    within outer: Rect,
  ) -> Bool {
    outer.minX <= inner.minX && inner.maxX <= outer.maxX
      && outer.minY <= inner.minY && inner.maxY <= outer.maxY
  }

  @Test(arguments: [FlowDirection.down, .right])
  func `the shapes in a frame are arranged inside it, along the diagram's flow`(
    direction: FlowDirection,
  ) throws {
    let connectors = try [Sample.connector("line", from: "a", to: "b")]
    let shapes = try [
      Sample.shape("group", form: .frame),
      Sample.shape("b", container: "group"),
      Sample.shape("a", container: "group"),
    ]

    let scene = try Sample.scene(shapes, connectors: connectors, direction: direction)

    let plain = try Sample.frames(
      in: Sample.scene(
        [Sample.shape("b"), Sample.shape("a")],
        connectors: connectors,
        direction: direction,
      ),
    )
    let frames = Sample.frames(in: scene)
    let group = try #require(frames["group"])
    let first = try #require(frames["a"])
    let second = try #require(frames["b"])
    #expect(Self.lies(first, within: group))
    #expect(Self.lies(second, within: group))
    #expect(Self.gap(from: first, to: second, flow: direction) >= 40)
    let plainFirst = try #require(plain["a"])
    let plainSecond = try #require(plain["b"])
    #expect(second.minX - first.minX == plainSecond.minX - plainFirst.minX)
    #expect(second.minY - first.minY == plainSecond.minY - plainFirst.minY)
  }

  @Test
  func `an arranged frame takes the room of its shapes and its padding, from the origin`() throws {
    let shapes = try [
      Sample.shape("group", form: .frame),
      Sample.shape("a", container: "group"),
      Sample.shape("b", container: "group"),
    ]

    let scene = try Sample.scene(shapes, connectors: [Sample.connector("line", from: "a", to: "b")])

    let frames = Sample.frames(in: scene)
    #expect(frames["group"] == Rect(x: 0, y: 0, width: 152, height: 184))
    #expect(frames["a"] == Rect(x: 16, y: 40, width: 120, height: 44))
    #expect(frames["b"] == Rect(x: 16, y: 124, width: 120, height: 44))
    #expect(try frames["group"] == Self.wrap(Self.union(of: ["a", "b"], in: frames)))
  }

  @Test
  func `an arranged frame inside a frame is wrapped first, then the frame round it`() throws {
    let shapes = try [
      Sample.shape("outer", form: .frame),
      Sample.shape("inner", form: .frame, container: "outer"),
      Sample.shape("a", container: "inner"),
    ]

    let scene = try Sample.scene(shapes, connectors: [])

    let frames = Sample.frames(in: scene)
    #expect(frames["outer"] == Rect(x: 0, y: 0, width: 184, height: 156))
    #expect(frames["inner"] == Rect(x: 16, y: 40, width: 152, height: 100))
    #expect(frames["a"] == Rect(x: 32, y: 80, width: 120, height: 44))
  }

  /// The scene draws an arranged frame with the same wrap as a parked one, so the layout's
  /// padding and the frame's own cannot drift apart.
  @Test(arguments: [FlowDirection.down, .right])
  func `every arranged frame is the wrap of the shapes in it`(direction: FlowDirection) throws {
    let shapes = try [
      Sample.shape("outer", form: .frame),
      Sample.shape("inner", form: .frame, container: "outer"),
      Sample.shape("a", container: "inner"),
      Sample.shape("b", title: Sample.text(count: 30), container: "inner"),
      Sample.shape("c", form: .ellipse, container: "outer"),
      Sample.shape("d"),
    ]
    let connectors = try [
      Sample.connector("first", from: "a", to: "b"),
      Sample.connector("second", from: "b", to: "c", label: "abc"),
      Sample.connector("third", from: "d", to: "a"),
    ]

    let scene = try Sample.scene(shapes, connectors: connectors, direction: direction)

    let frames = Sample.frames(in: scene)
    #expect(try frames["inner"] == Self.wrap(Self.union(of: ["a", "b"], in: frames)))
    #expect(try frames["outer"] == Self.wrap(Self.union(of: ["inner", "c"], in: frames)))
    let outer = try #require(frames["outer"])
    let shape = try #require(frames["d"])
    #expect(min(outer.minX, shape.minX) == 0)
    #expect(min(outer.minY, shape.minY) == 0)
    #expect(Self.gap(from: shape, to: outer, flow: direction) >= 40)
  }

  @Test(arguments: FramePairing.allCases, [FlowDirection.down, .right])
  func `a frame and what it is linked to do not overlap, and sit 40 or more apart`(
    pairing: FramePairing,
    direction: FlowDirection,
  ) throws {
    let shapes: [DiagramShape]
    let ends: (first: String, second: String)
    switch pairing {
    case .twoFrames:
      shapes = try [
        Sample.shape("second", form: .frame),
        Sample.shape("b", container: "second"),
        Sample.shape("first", form: .frame),
        Sample.shape("a", container: "first"),
      ]
      ends = ("first", "second")
    case .frameThenShape:
      shapes = try [
        Sample.shape("b"),
        Sample.shape("first", form: .frame),
        Sample.shape("a", container: "first"),
      ]
      ends = ("first", "b")
    case .shapeThenFrame:
      shapes = try [
        Sample.shape("second", form: .frame),
        Sample.shape("b", container: "second"),
        Sample.shape("a"),
      ]
      ends = ("a", "second")
    }

    let scene = try Sample.scene(
      shapes,
      connectors: [Sample.connector("line", from: "a", to: "b")],
      direction: direction,
    )

    let frames = Sample.frames(in: scene)
    let first = try #require(frames[ends.first])
    let second = try #require(frames[ends.second])
    #expect(!first.intersects(second))
    #expect(Self.gap(from: first, to: second, flow: direction) >= 40)
  }

  @Test(arguments: FrameEnd.allCases, [FlowDirection.down, .right])
  func `a connector that ends on a frame puts the frame after its source along the flow`(
    end: FrameEnd,
    direction: FlowDirection,
  ) throws {
    let frame = try [Sample.shape("group", form: .frame), Sample.shape("a", container: "group")]
    let plain = try Sample.shape("plain")
    let shapes = end == .target ? frame + [plain] : [plain] + frame
    let connector = try end == .target
      ? Sample.connector("line", from: "plain", to: "group")
      : Sample.connector("line", from: "group", to: "plain")

    let scene = try Sample.scene(shapes, connectors: [connector], direction: direction)

    let frames = Sample.frames(in: scene)
    let source = try #require(frames[end == .target ? "plain" : "group"])
    let target = try #require(frames[end == .target ? "group" : "plain"])
    #expect(Self.gap(from: source, to: target, flow: direction) >= 40)
  }

  @Test(arguments: [Size?.none, Size(width: 300, height: 150)], [FlowDirection.down, .right])
  func `a frame that holds nothing is arranged as a plain shape of its size`(
    size: Size?,
    direction: FlowDirection,
  ) throws {
    let connectors = try [Sample.connector("line", from: "a", to: "group")]

    let scene = try Sample.scene(
      [Sample.shape("group", form: .frame, size: size), Sample.shape("a")],
      connectors: connectors,
      direction: direction,
    )

    let plain = try Sample.scene(
      [
        Sample.shape("group", size: size ?? Size(width: 200, height: 114)),
        Sample.shape("a"),
      ],
      connectors: connectors,
      direction: direction,
    )
    #expect(Sample.frames(in: scene) == Sample.frames(in: plain))
  }

  @Test
  func `a frame with a size that holds shapes keeps them parked and keeps its size`() throws {
    let shapes = try [
      Sample.shape("a"),
      Sample.shape("b"),
      Sample.shape("group", form: .frame, size: Size(width: 300, height: 200)),
      Sample.shape("c", container: "group"),
    ]

    let scene = try Sample.scene(shapes, connectors: [Sample.connector("line", from: "a", to: "b")])

    let frames = Sample.frames(in: scene)
    #expect(frames["a"] == Rect(x: 0, y: 0, width: 120, height: 44))
    #expect(frames["b"] == Rect(x: 144, y: 0, width: 120, height: 44))
    #expect(frames["group"] == Rect(x: 288, y: 0, width: 300, height: 200))
    #expect(frames["c"] == Rect(x: 612, y: 0, width: 120, height: 44))
  }
}
