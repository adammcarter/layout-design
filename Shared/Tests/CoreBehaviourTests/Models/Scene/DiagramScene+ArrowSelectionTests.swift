import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct DiagramSceneArrowSelectionTests {
  /// How far from a line a press still lands on it, in scene units: twice a click's slop at
  /// actual size.
  private static let reach = 6.0

  /// A line laid out by the scene.
  enum Route: CaseIterable, CustomTestStringConvertible {
    /// Between two boxes side by side.
    case straight
    /// Between two boxes that do not face each other, so the line turns.
    case bent
    /// From a box round to itself.
    case loop

    var testDescription: String {
      switch self {
      case .straight: "a straight line"
      case .bent: "a bent line"
      case .loop: "a loop on one box"
      }
    }
  }

  /// A point and the item expected under it, if any.
  struct Probe: CustomTestStringConvertible {
    let point: Point
    let expected: String?

    var testDescription: String {
      "(\(point.x), \(point.y)) is \(expected ?? "empty canvas")"
    }
  }

  /// Placed boxes and one connector `line` laid out along the route.
  private static func scene(_ route: Route) throws -> DiagramScene {
    switch route {
    case .straight:
      try Sample.scene(
        [Sample.box("a", x: 0), Sample.box("b", x: 300)],
        connectors: [Sample.connector("line", from: "a", to: "b")],
      )
    case .bent:
      try Sample.scene(
        [Sample.box("a", x: 0), Sample.box("b", x: 300, y: 200)],
        connectors: [Sample.connector("line", from: "a", to: "b")],
      )
    case .loop:
      try Sample.scene(
        [Sample.box("a", x: 0)],
        connectors: [Sample.connector("line", from: "a", to: "a")],
      )
    }
  }

  @Test(arguments: Route.allCases)
  func `a press within the reach of any stretch of a line selects that line`(route: Route) throws {
    let scene = try Self.scene(route)
    let line = try ArrowProbe.connector("line", in: scene)
    if route == .bent {
      try #require(line.points.count > 2, "\(line.points) does not turn")
    }
    let probes = ArrowProbe.beside(line, by: Self.reach * 0.9).filter { point in
      ArrowProbe.isClear(point, in: scene)
    }
    try #require(probes.count >= line.points.count - 1)

    for probe in probes {
      #expect(scene.item(at: probe, reach: Self.reach)?.rawValue == "line", "\(probe)")
    }
  }

  @Test(arguments: Route.allCases)
  func `a press just past the reach of every stretch of a line is empty canvas`(
    route: Route,
  ) throws {
    let scene = try Self.scene(route)
    let line = try ArrowProbe.connector("line", in: scene)
    let probes = ArrowProbe.beside(line, by: Self.reach * 1.1).filter { point in
      ArrowProbe.isClear(point, in: scene) && ArrowProbe.distance(from: point, to: line) > Self
        .reach
    }
    try #require(probes.count >= line.points.count - 1)

    for probe in probes {
      #expect(scene.item(at: probe, reach: Self.reach) == nil, "\(probe)")
    }
  }

  @Test
  func `a press on an arrow's label pill selects the arrow, away from its line`() throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 0), Sample.box("b", x: 300)],
      connectors: [Sample.connector("a--b", from: "a", to: "b", label: "calls", subtitle: "rest")],
    )
    let connector = try ArrowProbe.connector("a--b", in: scene)
    let pill = try #require(connector.label?.frame)
    let corners = [
      Point(x: pill.minX + 1, y: pill.minY + 1),
      Point(x: pill.maxX - 1, y: pill.maxY - 1),
    ]

    for corner in corners {
      try #require(ArrowProbe.distance(from: corner, to: connector) > Self.reach)
      #expect(scene.item(at: corner, reach: Self.reach)?.rawValue == "a--b")
      #expect(scene.item(at: corner, reach: 0)?.rawValue == "a--b")
    }
  }

  /// A frame `f` round everything; a box `a`; a line `c` along y 100 from the frame's
  /// left side into the box and on, its label's pill over the box's right edge; and a note's
  /// card `n` over the label's right end and the line.
  private static func stacked() throws -> DiagramScene {
    try Sample.plainScene(
      [
        Sample.plainShape("f", form: .frame, frame: Rect(x: 0, y: 0, width: 400, height: 300)),
        Sample.plainShape("a", frame: Rect(x: 120, y: 60, width: 60, height: 80)),
      ],
      connectors: [
        Sample.plainConnector(
          "c",
          points: [Point(x: 0, y: 100), Point(x: 340, y: 100)],
          label: Rect(x: 160, y: 90, width: 80, height: 20),
        ),
      ],
      notes: [Sample.plainNote("n", frame: Rect(x: 220, y: 80, width: 60, height: 60))],
    )
  }

  @Test(
    arguments: [
      Probe(point: Point(x: 230, y: 95), expected: "n"),
      Probe(point: Point(x: 260, y: 101), expected: "n"),
      Probe(point: Point(x: 170, y: 95), expected: "c"),
      Probe(point: Point(x: 130, y: 103), expected: "a"),
      Probe(point: Point(x: 121, y: 99), expected: "a"),
      Probe(point: Point(x: 130, y: 70), expected: "a"),
      Probe(point: Point(x: 50, y: 104), expected: "c"),
      Probe(point: Point(x: 300, y: 96), expected: "c"),
      Probe(point: Point(x: 50, y: 110), expected: "f"),
      Probe(point: Point(x: 500, y: 100), expected: nil),
    ],
  )
  func `a card beats a label, a label a box, a box a line, and a line a frame`(
    probe: Probe,
  ) throws {
    let scene = try Self.stacked()

    #expect(scene.item(at: probe.point, reach: Self.reach)?.rawValue == probe.expected)
  }

  @Test
  func `a press on a line inside a group, from a child to its group, selects the line`() throws {
    let scene = try Sample.scene(
      [
        Sample.shape("g", form: .frame),
        Sample.shape(
          "c",
          at: Point(x: 0, y: 0),
          size: Size(width: 100, height: 40),
          container: "g",
        ),
        Sample.shape(
          "d",
          at: Point(x: 300, y: 200),
          size: Size(width: 100, height: 40),
          container: "g",
        ),
      ],
      connectors: [Sample.connector("c--g", from: "c", to: "g")],
    )
    let group = try DragSample.frame(of: "g", in: scene)
    let child = try DragSample.frame(of: "c", in: scene)
    let line = try ArrowProbe.connector("c--g", in: scene)
    let probes = ArrowProbe.beside(line, by: 2).filter { point in
      ArrowProbe.isClear(point, in: scene) && group.contains(point) && !child.contains(point)
    }
    try #require(!probes.isEmpty, "no stretch of \(line.points) lies inside \(group)")

    for probe in probes {
      #expect(scene.item(at: probe, reach: Self.reach)?.rawValue == "c--g", "\(probe)")
    }
  }

  @Test
  func `selecting marks the arrows named as it marks boxes, and keeps the bounds`() throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 0), Sample.box("b", x: 300)],
      connectors: [
        Sample.connector("a--b", from: "a", to: "b", label: "calls"),
        Sample.connector("b--a", from: "b", to: "a"),
      ],
    )

    let selected = try scene.selecting(Sample.identifiers(["a", "b--a"]))
    let again = try selected.selecting(Sample.identifiers(["a--b"]))

    #expect(scene.connectors.map(\.isSelected) == [false, false])
    #expect(selected.connectors.map(\.isSelected) == [false, true])
    #expect(selected.shapes.map(\.isSelected) == [true, false])
    #expect(again.connectors.map(\.isSelected) == [true, false])
    #expect(again.shapes.map(\.isSelected) == [false, false])
    #expect(selected.bounds == scene.bounds)
    #expect(again.bounds == scene.bounds)
    #expect(selected.connectors.map(\.points) == scene.connectors.map(\.points))
    #expect(again.connectors.map(\.label) == scene.connectors.map(\.label))
  }
}
