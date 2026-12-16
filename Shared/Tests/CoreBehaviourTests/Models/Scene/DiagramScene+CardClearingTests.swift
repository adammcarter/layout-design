import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// When no shape has a place, the arranged block of shapes keeps clear of every placed figure's
/// card and every placed free note's card: the whole block moves down, by one translation, until
/// it keeps the box gap to each, and nothing inside it changes.
struct DiagramSceneCardClearingTests {
  /// The gap an arrangement keeps between boxes.
  private static let boxGap = 40.0

  /// Room for rounding.
  private static let give = 0.5

  /// Boxes `a`, `b` and `c` with no place, `a--b` and `b--c` labelled, in an unsized frame
  /// `group` when framed, with the cards given.
  private static func diagram(
    figures: [DiagramFigure] = [],
    notes: [DiagramNote] = [],
    isFramed: Bool = false,
    direction: FlowDirection = .down,
  ) throws -> Diagram {
    let container = isFramed ? "group" : nil
    let frame = try Sample.shape("group", form: .frame, title: "Group")
    return try Diagram(
      title: "Block",
      direction: direction,
      shapes: (isFramed ? [frame] : []) + ["a", "b", "c"].map { name in
        try Sample.shape(name, container: container)
      },
      connectors: [
        Sample.connector("a--b", from: "a", to: "b", label: "calls"),
        Sample.connector("b--c", from: "b", to: "c", label: "reads"),
      ],
      notes: notes,
      figures: figures,
    )
  }

  /// Every rectangle of the block that a card must not touch: each shape's frame, a frame's
  /// title included, and each connector's label.
  private static func blockRects(in scene: DiagramScene) -> [Rect] {
    scene.shapes.map(\.frame) + scene.connectors.compactMap(\.label?.frame)
  }

  /// The gap between two rectangles, the wider of across and down; below 0 when they overlap.
  private static func gap(
    between first: Rect,
    and second: Rect,
  ) -> Double {
    max(
      max(first.minX - second.maxX, second.minX - first.maxX),
      max(first.minY - second.maxY, second.minY - first.maxY),
    )
  }

  /// The union of the rectangles.
  private static func union(of rects: [Rect]) throws -> Rect {
    let first = try #require(rects.first)
    return rects.dropFirst().reduce(first) { bounds, rect in
      bounds.union(rect)
    }
  }

  @Test(
    arguments: [Point(x: 0, y: 0), Point(x: 40, y: 60), Point(x: 150, y: -20)],
    [false, true],
  )
  func `a block arranged from nothing keeps the box gap to a placed figure's card`(
    point: Point,
    isFramed: Bool,
  ) throws {
    let figure = try FigureSample.figure("big", at: point)
    let diagram = try Self.diagram(figures: [figure], isFramed: isFramed)

    let scene = DragSample.scene(of: diagram)

    let card = try FigureSample.card(of: "big", in: scene)
    #expect(card.origin == point)
    for rect in Self.blockRects(in: scene) {
      #expect(Self.gap(between: rect, and: card) >= Self.boxGap - Self.give, "\(rect) by \(card)")
    }
  }

  @Test(arguments: [Point(x: 0, y: 0), Point(x: 40, y: 60)])
  func `a block arranged from nothing keeps the box gap to a placed free note's card`(
    point: Point,
  ) throws {
    let note = try Sample.note("free", text: "kept here", at: point)
    let diagram = try Self.diagram(notes: [note])

    let scene = DragSample.scene(of: diagram)

    let card = try #require(scene.notes.first).frame
    #expect(card.origin == point)
    for rect in Self.blockRects(in: scene) {
      #expect(Self.gap(between: rect, and: card) >= Self.boxGap - Self.give, "\(rect) by \(card)")
    }
  }

  @Test
  func `a block clears every card it would meet, the lowest last`() throws {
    let figures = try [
      FigureSample.figure("top", at: Point(x: 0, y: 0)),
      FigureSample.figure("under", at: Point(x: 60, y: 280)),
    ]
    let diagram = try Self.diagram(figures: figures)

    let scene = DragSample.scene(of: diagram)

    for name in ["top", "under"] {
      let card = try FigureSample.card(of: name, in: scene)
      for rect in Self.blockRects(in: scene) {
        #expect(Self.gap(between: rect, and: card) >= Self.boxGap - Self.give)
      }
    }
  }

  @Test(arguments: [FlowDirection.down, .right], [false, true])
  func `the block moves whole: its shapes and connectors are those with no card, moved down`(
    direction: FlowDirection,
    isFramed: Bool,
  ) throws {
    let figure = try FigureSample.figure("big", at: Point(x: 0, y: 0))
    let alone = try DragSample.scene(of: Self.diagram(isFramed: isFramed, direction: direction))
    let top = try Self.union(of: Self.blockRects(in: alone)).minY

    let scene = try DragSample.scene(
      of: Self.diagram(figures: [figure], isFramed: isFramed, direction: direction),
    )

    let card = try FigureSample.card(of: "big", in: scene)
    let shift = try Self.union(of: Self.blockRects(in: scene)).minY - top
    #expect(shift == card.maxY + Self.boxGap - top)

    var moved = alone
    for index in moved.shapes.indices {
      moved.shapes[index].frame.origin.y += shift
    }
    #expect(scene.shapes.map(\.frame) == moved.shapes.map(\.frame))
    #expect(scene.connectors.map(\.points) == alone.connectors.map { connector in
      connector.points.map { point in
        Point(x: point.x, y: point.y + shift)
      }
    })
    #expect(scene.connectors.map(\.label?.frame) == alone.connectors.map { connector in
      connector.label.map { label in
        Rect(
          origin: Point(x: label.frame.minX, y: label.frame.minY + shift),
          size: label.frame.size,
        )
      }
    })
  }

  @Test
  func `with no placed card the block is arranged from the origin, as it always was`() throws {
    let shapes = try [Sample.shape("a"), Sample.shape("b"), Sample.shape("c")]
    let connectors = try [
      Sample.connector("first", from: "a", to: "b"),
      Sample.connector("second", from: "b", to: "c"),
    ]
    let plain = try Diagram(
      title: "Plain",
      direction: .down,
      shapes: shapes,
      connectors: connectors,
      notes: [Sample.note("pinned", pinnedTo: "b"), Sample.note("parked")],
    )
    let withFigures = try Diagram(
      title: "Plain",
      direction: .down,
      shapes: shapes,
      connectors: connectors,
      notes: plain.notes,
      figures: [
        FigureSample.figure("waiting"),
        FigureSample.figure("far", at: Point(x: 2000, y: 0)),
      ],
    )

    let scene = DragSample.scene(of: plain)
    let other = DragSample.scene(of: withFigures)

    let frames = Sample.frames(in: scene)
    #expect(frames["a"] == Rect(x: 0, y: 0, width: 120, height: 44))
    #expect(frames["b"]?.origin == Point(x: 0, y: 84))
    #expect(frames["c"]?.origin == Point(x: 0, y: 168))
    #expect(other.shapes == scene.shapes)
    #expect(other.connectors == scene.connectors)
    #expect(other.notes.first == scene.notes.first)
  }

  @Test
  func `shapes parked from nothing in a sized frame keep the box gap to a placed card`() throws {
    let diagram = try Diagram(
      title: "Parked",
      direction: .down,
      shapes: [
        Sample.shape("group", form: .frame, size: Size(width: 300, height: 200)),
        Sample.shape("a", container: "group"),
        Sample.shape("b"),
      ],
      connectors: [],
      notes: [],
      figures: [FigureSample.figure("big", at: Point(x: 0, y: 0))],
    )

    let scene = DragSample.scene(of: diagram)

    let card = try FigureSample.card(of: "big", in: scene)
    for rect in Self.blockRects(in: scene) {
      #expect(Self.gap(between: rect, and: card) >= Self.boxGap - Self.give, "\(rect) by \(card)")
    }
  }

  @Test
  func `a card nearer than the box gap but not on the block still moves it`() throws {
    let alone = try DragSample.scene(of: Self.diagram())
    let block = try Self.union(of: Self.blockRects(in: alone))
    let figure = try FigureSample.figure("near", at: Point(x: block.maxX + 10, y: 0))

    let scene = try DragSample.scene(of: Self.diagram(figures: [figure]))

    let card = try FigureSample.card(of: "near", in: scene)
    #expect(try Self.union(of: Self.blockRects(in: scene)).minY == card.maxY + Self.boxGap)
  }
}
