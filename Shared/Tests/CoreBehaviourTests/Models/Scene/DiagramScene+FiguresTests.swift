import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// A figure's card in the scene, and where an unplaced figure lands.
struct DiagramSceneFiguresTests {
  private static func scene(of diagram: Diagram) -> DiagramScene {
    DragSample.scene(of: diagram)
  }

  /// Whether two rectangles share any area.
  private static func overlaps(
    _ one: Rect,
    _ other: Rect,
  ) -> Bool {
    one.minX < other.maxX && other.minX < one.maxX && one.minY < other.maxY
      && other.minY < one.maxY
  }

  @Test
  func `a titled figure's card holds its title strip on top of its picture, with padding`(
  ) throws {
    let scene = try Self.scene(of: FigureSample.diagram())

    let figure = try FigureSample.figure("f", in: scene)

    #expect(figure.frame == Rect(x: 400, y: 0, width: 224, height: 168))
    #expect(figure.pictureFrame == Rect(x: 412, y: 36, width: 200, height: 120))
    let title = try #require(figure.title)
    #expect(title.text == "Flow")
    #expect(title.role == .subtitle)
    #expect(title.frame == Rect(x: 412, y: 12, width: 200, height: 16))
    #expect(!title.isCentered)
  }

  @Test
  func `an untitled figure's card is its picture with padding all round and no title`() throws {
    let scene = try Self.scene(of: FigureSample.diagram())

    let figure = try FigureSample.figure("g", in: scene)

    #expect(figure.frame == Rect(x: 400, y: 300, width: 124, height: 84))
    #expect(figure.pictureFrame == Rect(x: 412, y: 312, width: 100, height: 60))
    #expect(figure.title == nil)
    #expect(!figure.isSelected)
  }

  @Test(arguments: [
    ("Flow", "Something else altogether", true),
    ("", "", true),
    ("Flow", "", false),
  ])
  func `a card's size depends only on the picture's size and whether there is a title`(
    first: String,
    second: String,
    isSame: Bool,
  ) throws {
    let one = try FigureSample.figure("f", title: first, at: .zero)
    let other = try FigureSample.figure(
      "f",
      title: second,
      source: "sequenceDiagram\n a->>b: hi",
      at: .zero,
    )

    let oneCard = try FigureSample.card(of: "f", in: Self.scene(of: FigureSample.alone([one])))
    let otherCard = try FigureSample.card(
      of: "f",
      in: Self.scene(of: FigureSample.alone([other])),
    )

    #expect((oneCard == otherCard) == isSame)
  }

  @Test
  func `a long title keeps its words and is drawn in a line as wide as the picture`() throws {
    let title = String(repeating: "Checkout ", count: 13)
    let figure = try FigureSample.figure("f", title: title, at: .zero)

    let scene = try Self.scene(of: FigureSample.alone([figure]))

    let drawn = try #require(FigureSample.figure("f", in: scene).title)
    #expect(drawn.text == title)
    #expect(drawn.frame.size.width == 200)
    #expect(Double(title.count) * FixedWidthMeasurer.characterWidth > drawn.frame.size.width)
    #expect(try FigureSample.card(of: "f", in: scene).size.width == 224)
  }

  @Test
  func `the scene's bounds reach round every figure's card`() throws {
    let scene = try Self.scene(of: FigureSample.diagram())

    let bounds = try #require(scene.bounds)

    #expect(bounds.maxX == 624)
    #expect(bounds.maxY == 384)
    #expect(bounds.minX == 0)
  }

  @Test
  func `a diagram of only figures has bounds round them`() throws {
    let figure = try FigureSample.figure("f", at: Point(x: 50, y: 60))

    let scene = try Self.scene(of: FigureSample.alone([figure]))

    #expect(scene.bounds == Rect(x: 50, y: 60, width: 224, height: 144))
  }

  @Test
  func `a selected figure is marked, and the selection's bounds are its card`() throws {
    let scene = try Self.scene(of: FigureSample.diagram())

    let marked = try scene.selecting([Sample.identifier("g")])

    #expect(try FigureSample.figure("g", in: marked).isSelected)
    #expect(try !FigureSample.figure("f", in: marked).isSelected)
    #expect(marked.selectionBounds == Rect(x: 400, y: 300, width: 124, height: 84))
  }

  @Test
  func `the selection's bounds take a figure and a box together`() throws {
    let scene = try Self.scene(of: FigureSample.diagram())

    let marked = try scene.selecting([Sample.identifier("a"), Sample.identifier("g")])

    #expect(marked.selectionBounds == Rect(x: 0, y: 0, width: 524, height: 384))
  }

  @Test
  func `an unplaced figure in a diagram of nothing else lands at the origin`() throws {
    let figure = try FigureSample.figure("f", title: "Flow")

    let scene = try Self.scene(of: FigureSample.alone([figure]))

    #expect(try FigureSample.card(of: "f", in: scene) == Rect(x: 0, y: 0, width: 224, height: 168))
  }

  @Test(arguments: [FlowDirection.down, .right])
  func `unplaced figures in a crowded diagram land on nothing drawn and on no other figure`(
    direction: FlowDirection,
  ) throws {
    let crowded = try DragSample.arranged(direction)
    let drawn = try #require(Self.scene(of: crowded).bounds)
    let placed = try FigureSample.figure(
      "placed",
      at: Point(x: drawn.minX + 100, y: drawn.maxY + 30),
    )
    let diagram = try crowded.applying([
      .addFigure(placed),
      .addFigure(FigureSample.figure("first", title: "First")),
      .addFigure(FigureSample.figure("second", size: Size(width: 300, height: 40))),
    ])

    let scene = Self.scene(of: diagram)

    let walls = scene.shapes.filter { $0.form != .frame }.map(\.frame)
      + scene.notes.map(\.frame)
      + scene.connectors.compactMap(\.label?.frame)
    for name in ["first", "second"] {
      let card = try FigureSample.card(of: name, in: scene)
      let others = scene.figures.filter { $0.id.rawValue != name }.map(\.frame)
      let onWalls = walls.filter { wall in
        Self.overlaps(card, wall)
      }
      let onFigures = others.filter { other in
        Self.overlaps(card, other)
      }
      #expect(onWalls.isEmpty, "\(name) lands on something")
      #expect(onFigures.isEmpty, "\(name) lands on a figure")
    }
  }

  @Test
  func `an unplaced figure lands clear of a free note lying under the boxes`() throws {
    let diagram = try Diagram(
      title: "Note below",
      direction: .down,
      shapes: [Sample.box("a", x: 0)],
      connectors: [],
      notes: [Sample.note("low", at: Point(x: 0, y: 60))],
      figures: [FigureSample.figure("f")],
    )

    let scene = Self.scene(of: diagram)

    let note = try #require(scene.notes.first).frame
    let card = try FigureSample.card(of: "f", in: scene)
    #expect(!Self.overlaps(card, note))
    #expect(card.origin == Point(x: 0, y: note.maxY + 40))
  }

  @Test
  func `an unplaced figure moves nothing else, placed or laid out`() throws {
    let crowded = try DragSample.arranged()
    let withFigures = try crowded.applying([
      .addFigure(FigureSample.figure("first", title: "First")),
      .addFigure(FigureSample.figure("second")),
    ])

    let before = Self.scene(of: crowded)
    let after = Self.scene(of: withFigures)

    #expect(after.shapes == before.shapes)
    #expect(after.connectors == before.connectors)
    #expect(after.notes == before.notes)
    #expect(after.figures.count == 2)
  }

  @Test
  func `a placed figure stays where it was placed, whatever else is unplaced`() throws {
    let diagram = try DragSample.arranged().applying([
      .addFigure(FigureSample.figure("f", at: Point(x: -500, y: 70))),
      .addFigure(FigureSample.figure("g")),
    ])

    let scene = Self.scene(of: diagram)

    #expect(try FigureSample.card(of: "f", in: scene).origin == Point(x: -500, y: 70))
  }
}
