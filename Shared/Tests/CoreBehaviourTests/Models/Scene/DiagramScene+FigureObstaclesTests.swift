import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// A placed figure's card is an obstacle for what the scene places itself: a new shape with no
/// place and a note with no place never land on it, as they never land on a box or a note card.
struct DiagramSceneFigureObstaclesTests {
  /// A large card placed where the item would land without it.
  private static func blocking(at point: Point) throws -> DiagramFigure {
    try FigureSample.figure("big", at: point, size: Size(width: 500, height: 300))
  }

  /// Whether two rectangles share any area.
  private static func overlaps(
    _ one: Rect,
    _ other: Rect,
  ) -> Bool {
    one.minX < other.maxX && other.minX < one.maxX && one.minY < other.maxY
      && other.minY < one.maxY
  }

  /// Box `a` placed at the origin, and box `n` with no place, joined from `a` or not.
  private static func landing(
    isJoined: Bool,
    figure: DiagramFigure,
  ) throws -> Diagram {
    try Diagram(
      title: "Landing",
      direction: .down,
      shapes: [
        Sample.box("a", x: 0),
        Sample.shape("n", size: Size(width: 100, height: 40)),
      ],
      connectors: isJoined ? [Sample.connector("a--n", from: "a", to: "n")] : [],
      notes: [],
      figures: [figure],
    )
  }

  @Test
  func `a new shape landing beside its neighbour keeps off a placed figure's card`() throws {
    let diagram = try Self.landing(isJoined: true, figure: Self.blocking(at: Point(x: -200, y: 41)))

    let scene = DragSample.scene(of: diagram)

    let shape = try DragSample.frame(of: "n", in: scene)
    let card = try FigureSample.card(of: "big", in: scene)
    #expect(!Self.overlaps(shape, card), "\(shape) lands on \(card)")
  }

  @Test
  func `a new shape going past the drawing keeps off a placed figure's card`() throws {
    let diagram = try Self.landing(
      isJoined: false,
      figure: Self.blocking(at: Point(x: 101, y: -50)),
    )

    let scene = DragSample.scene(of: diagram)

    let shape = try DragSample.frame(of: "n", in: scene)
    let card = try FigureSample.card(of: "big", in: scene)
    #expect(!Self.overlaps(shape, card), "\(shape) lands on \(card)")
  }

  @Test
  func `a free note with no place is parked clear of a placed figure's card`() throws {
    let diagram = try Diagram(
      title: "Free note",
      direction: .down,
      shapes: [Sample.box("a", x: 0)],
      connectors: [],
      notes: [Sample.note("free")],
      figures: [Self.blocking(at: Point(x: 0, y: 41))],
    )

    let scene = DragSample.scene(of: diagram)

    let note = try #require(scene.notes.first).frame
    let card = try FigureSample.card(of: "big", in: scene)
    #expect(!Self.overlaps(note, card), "\(note) lands on \(card)")
  }

  @Test
  func `a pinned note with no place finds room clear of a placed figure's card`() throws {
    let diagram = try Diagram(
      title: "Pinned note",
      direction: .down,
      shapes: [Sample.box("a", x: 0)],
      connectors: [],
      notes: [Sample.note("pinned", pinnedTo: "a")],
      figures: [Self.blocking(at: Point(x: -200, y: -325))],
    )

    let scene = DragSample.scene(of: diagram)

    let note = try #require(scene.notes.first).frame
    let card = try FigureSample.card(of: "big", in: scene)
    #expect(!Self.overlaps(note, card), "\(note) lands on \(card)")
  }
}
