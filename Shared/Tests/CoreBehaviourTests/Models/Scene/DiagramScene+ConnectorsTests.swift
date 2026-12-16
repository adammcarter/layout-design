import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct DiagramSceneConnectorsTests {
  private static func boxes() throws -> [DiagramShape] {
    try [
      Sample.box("a", x: 0),
      Sample.box("b", x: 300),
      Sample.box("c", x: 0, y: 200),
    ]
  }

  @Test
  func `connectors come in diagram order`() throws {
    let scene = try Sample.scene(
      Self.boxes(),
      connectors: [
        Sample.connector("second", from: "a", to: "c"),
        Sample.connector("first", from: "a", to: "b"),
      ],
    )

    #expect(scene.connectors.map(\.id.rawValue) == ["second", "first"])
  }

  @Test
  func `connectors between the same two shapes run side by side, whichever way they point`()
    throws
  {
    let scene = try Sample.scene(
      Self.boxes(),
      connectors: [
        Sample.connector("there", from: "a", to: "b"),
        Sample.connector("back", from: "b", to: "a"),
      ],
    )

    #expect(scene.connectors.map(\.points) == [
      [Point(x: 100, y: 12), Point(x: 300, y: 12)],
      [Point(x: 300, y: 28), Point(x: 100, y: 28)],
    ])
  }

  @Test
  func `connectors that share only one shape each run from the middle of its side`() throws {
    let scene = try Sample.scene(
      Self.boxes(),
      connectors: [
        Sample.connector("across", from: "a", to: "b"),
        Sample.connector("down", from: "a", to: "c"),
      ],
    )

    #expect(scene.connectors.map(\.points) == [
      [Point(x: 100, y: 20), Point(x: 300, y: 20)],
      [Point(x: 50, y: 40), Point(x: 50, y: 200)],
    ])
  }

  @Test
  func `connectors that leave one side of a shape leave it side by side`() throws {
    let scene = try Sample.scene(
      [
        Sample.box("a", x: 0),
        Sample.box("left", x: -200, y: 200),
        Sample.box("right", x: 200, y: 200),
      ],
      connectors: [
        Sample.connector("first", from: "a", to: "right"),
        Sample.connector("second", from: "a", to: "left"),
      ],
    )

    #expect(scene.connectors.map(\.points.first) == [Point(x: 58, y: 40), Point(x: 42, y: 40)])
  }

  @Test
  func `a connector goes round a shape that is in its way`() throws {
    let scene = try Sample.scene(
      [
        Sample.box("a", x: 0),
        Sample.box("between", x: 0, y: 100),
        Sample.box("c", x: 0, y: 200),
      ],
      connectors: [Sample.connector("skip", from: "a", to: "c")],
    )

    #expect(scene.connectors.map(\.points) == [
      [
        Point(x: 100, y: 20),
        Point(x: 124, y: 20),
        Point(x: 124, y: 220),
        Point(x: 100, y: 220),
      ],
    ])
  }

  @Test
  func `a connector goes round a frame that holds neither of its shapes`() throws {
    let frame = try Sample.shape(
      "group",
      form: .frame,
      at: Point(x: 150, y: -50),
      size: Size(width: 100, height: 140),
    )
    let shapes = try [Sample.box("a", x: 0), frame, Sample.box("c", x: 300)]
    let connectors = try [Sample.connector("round", from: "a", to: "c")]
    var solid = frame
    solid.form = .rectangle

    let scene = try Sample.scene(shapes, connectors: connectors)

    let round = try Sample.scene([shapes[0], solid, shapes[2]], connectors: connectors)
    #expect(scene.connectors.map(\.points) == round.connectors.map(\.points))
    #expect(scene.connectors.first?.points.count ?? 0 > 2)
  }

  @Test
  func `a connector from a shape inside a frame runs straight out through the frame`() throws {
    let scene = try Sample.scene(
      [
        Sample.shape(
          "a",
          at: .zero,
          size: Size(width: 100, height: 40),
          container: "group",
        ),
        Sample.shape("group", form: .frame),
        Sample.box("c", x: 300),
      ],
      connectors: [Sample.connector("out", from: "a", to: "c")],
    )

    #expect(scene.connectors.map(\.points) == [[Point(x: 100, y: 20), Point(x: 300, y: 20)]])
  }

  /// With a shape in the way the connector has to find a way round it, which it cannot do
  /// shut inside the frame: it would keep the straight line.
  @Test
  func `a connector from a shape in a frame goes out of it and round what is in its way`() throws {
    let inside = try Sample.shape(
      "a",
      at: .zero,
      size: Size(width: 100, height: 40),
      container: "group",
    )
    let frame = try Sample.shape(
      "group",
      form: .frame,
      at: Point(x: -60, y: -80),
      size: Size(width: 220, height: 200),
    )
    let rest = try [Sample.box("b", x: 200), Sample.box("c", x: 400)]
    let connectors = try [Sample.connector("out", from: "a", to: "c")]

    let scene = try Sample.scene([inside, frame] + rest, connectors: connectors)

    let plain = try Sample.scene([Sample.box("a", x: 0)] + rest, connectors: connectors)
    #expect(scene.connectors.map(\.points) == plain.connectors.map(\.points))
    #expect(scene.connectors.first?.points.count ?? 0 > 2)
  }

  @Test
  func `bounds take in a connector's line, heads, label and badge`() throws {
    var looping = try Sample.connector("c", from: "a", to: "a", label: "retries")
    looping.badge = Sample.badge

    let scene = try Sample.scene(
      [Sample.shape("a", at: .zero, size: Size(width: 100, height: 80))],
      connectors: [looping],
    )

    #expect(scene.bounds == Rect(x: 0, y: -32.5, width: 168.5, height: 112.5))
  }
}
