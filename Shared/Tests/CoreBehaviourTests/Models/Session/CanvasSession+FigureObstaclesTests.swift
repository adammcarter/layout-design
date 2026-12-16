import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// What the Insert menu adds, and what a change from outside adds with no place, keeps off a
/// placed figure's card, as it keeps off a box or a note card.
struct CanvasSessionFigureObstaclesTests {
  /// Box `a` placed at the origin and a figure of the picture size placed under it, where a new
  /// item would otherwise go.
  private static func diagram(
    picture: Size = Size(width: 500, height: 300),
  ) throws -> Diagram {
    try Diagram(
      title: "Figure below",
      direction: .down,
      shapes: [Sample.box("a", x: 0)],
      connectors: [],
      notes: [],
      figures: [
        FigureSample.figure(
          "big",
          at: Point(x: -200, y: 41),
          size: picture,
        ),
      ],
    )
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
  func `a shape inserted around a point on a figure's card lands clear of it`() throws {
    let diagram = try Self.diagram(picture: Size(width: 200, height: 100))
    let scene = DragSample.scene(of: diagram)
    let card = try FigureSample.card(of: "big", in: scene)

    let insertion = try #require(CanvasSession().insertion(
      of: Sample.shape("new", title: "New", size: Size(width: 100, height: 40)),
      around: card.center,
      on: scene,
      of: diagram,
      measurer: FixedWidthMeasurer(),
    ))

    let after = try DragSample.scene(of: diagram.applying(insertion.edits))
    let shape = try DragSample.frame(of: insertion.item.rawValue, in: after)
    #expect(!Self.overlaps(shape, card), "\(shape) lands on \(card)")
  }

  @Test
  func `a free note inserted around a point on a figure's card lands clear of it`() throws {
    let diagram = try Self.diagram(picture: Size(width: 200, height: 100))
    let scene = DragSample.scene(of: diagram)
    let card = try FigureSample.card(of: "big", in: scene)

    let insertion = try #require(CanvasSession().noteInsertion(
      of: Sample.note("new", text: ""),
      around: card.center,
      on: scene,
      of: diagram,
      measurer: FixedWidthMeasurer(),
    ))

    let after = try DragSample.scene(of: diagram.applying(insertion.edits))
    let note = try #require(after.notes.first { $0.id == insertion.item }).frame
    #expect(!Self.overlaps(note, card), "\(note) lands on \(card)")
  }

  @Test
  func `a shape added from outside beside a box is saved clear of a figure's card`() throws {
    let diagram = try Self.diagram()
    let card = try FigureSample.card(of: "big", in: DragSample.scene(of: diagram))

    let changed = try diagram.applyingFromOutside(
      [
        .addShape(Sample.shape("n", size: Size(width: 100, height: 40))),
        .addConnector(Sample.connector("a--n", from: "a", to: "n")),
      ],
      measurer: FixedWidthMeasurer(),
    )

    let saved = try #require(changed.shapes.first { $0.id.rawValue == "n" }?.position)
    let shape = Rect(origin: saved.point, size: Size(width: 100, height: 40))
    #expect(!Self.overlaps(shape, card), "\(shape) is saved on \(card)")
  }

  @Test
  func `a free note added from outside is saved clear of a figure's card`() throws {
    let diagram = try Self.diagram()
    let card = try FigureSample.card(of: "big", in: DragSample.scene(of: diagram))

    let changed = try diagram.applyingFromOutside(
      [.addNote(Sample.note("free"))],
      measurer: FixedWidthMeasurer(),
    )

    let note = try #require(DragSample.scene(of: changed).notes.first).frame
    #expect(!Self.overlaps(note, card), "\(note) is saved on \(card)")
  }
}
