import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Dragging, snapping and lining up a figure, as a shape or a note is.
struct CanvasSessionFigureDraggingTests {
  /// The named figure's saved place in the diagram the session shows.
  private static func position(
    of name: String,
    in session: CanvasSession,
    of diagram: Diagram,
  ) throws -> DiagramPosition? {
    try FigureSample.stored(name, in: session.shown(diagram)).position
  }

  @Test
  func `dragging a figure moves it by the travel, placed by a person`() throws {
    let diagram = try FigureSample.diagram()
    var session = CanvasSession()

    session.drop(from: Point(x: 450, y: 320), through: [Point(x: 480, y: 377)], of: diagram)

    let edits = session.edits(on: diagram)
    #expect(try edits == [
      .move(
        Sample.identifier("g"),
        to: DiagramPosition(point: Point(x: 430, y: 357), isPlacedByPerson: true),
      ),
    ])
    #expect(try FigureSample.undoesExactly(edits, on: diagram))
  }

  @Test
  func `a press on a figure that stays within the slop moves nothing`() throws {
    let diagram = try FigureSample.diagram()
    var session = CanvasSession()

    session.drop(from: Point(x: 450, y: 320), through: [Point(x: 452, y: 321)], of: diagram)

    #expect(session.edits(on: diagram).isEmpty)
  }

  @Test
  func `dragging an unplaced figure saves it where it was dropped and pins the rest`() throws {
    let diagram = try FigureSample.diagram(extra: [FigureSample.figure("h")]).applying([
      .addNote(Sample.note("loose")),
    ])
    let scene = DragSample.scene(of: diagram)
    let card = try FigureSample.card(of: "h", in: scene)
    let loose = try #require(scene.notes.first { $0.id.rawValue == "loose" }).frame.origin
    var session = CanvasSession()

    session.drop(
      from: card.center,
      through: [DragSample.point(card.center, movedBy: 100, 50)],
      of: diagram,
    )

    let saved = try Self.position(of: "h", in: session, of: diagram)
    #expect(card.origin == Point(x: 0, y: 497))
    #expect(saved == DiagramPosition(point: Point(x: 100, y: 547), isPlacedByPerson: true))
    let after = session.shown(diagram)
    #expect(try TextSample.note("loose", in: after).position == DiagramPosition(
      point: loose,
      isPlacedByPerson: false,
    ))
    #expect(try FigureSample.undoesExactly(session.edits(on: diagram), on: diagram))
  }

  @Test
  func `a figure dragged with a selected box moves with it by the same travel`() throws {
    let diagram = try FigureSample.diagram()
    var session = try FigureSample.session(selecting: ["a", "g"], of: diagram)
    let start = Point(x: 450, y: 320)
    let scene = DragSample.scene(of: diagram)
    session.handle(
      .pressed(point: start, slop: CanvasSession.slop, extending: false),
      on: scene,
      of: diagram,
    )
    session.handle(.moved(to: Point(x: 470, y: 333)), on: scene, of: diagram)
    session.handle(.released(point: Point(x: 470, y: 333)), on: scene, of: diagram)

    let shown = session.shown(diagram)

    #expect(try FigureSample.stored("g", in: shown).position?.point == Point(x: 420, y: 313))
    #expect(try TextSample.shape("a", in: shown).position?.point == Point(x: 20, y: 13))
  }

  @Test(arguments: [
    [Point(x: 455, y: 307)],
    [Point(x: 300, y: 200), Point(x: 403, y: 263)],
    [Point(x: 456, y: 41)],
  ])
  func `a dragged figure clicks into line exactly as a box of the same frame would`(
    path: [Point],
  ) throws {
    let figure = try FigureSample.figure(
      "m",
      at: Point(x: 0, y: 300),
      size: Size(width: 76, height: 40),
    )
    let base = try Diagram(
      title: "Snap",
      direction: .down,
      shapes: [Sample.box("t", x: 400, y: 300)],
      connectors: [],
      notes: [],
    )
    let withFigure = try base.applying([.addFigure(figure)])
    let withBox = try base.applying([
      .addShape(Sample.shape("m", at: Point(x: 0, y: 300), size: Size(width: 100, height: 64))),
    ])
    let card = try FigureSample.card(of: "m", in: DragSample.scene(of: withFigure))
    let box = try DragSample.frame(of: "m", in: DragSample.scene(of: withBox))
    try #require(card == box)
    var figureSession = CanvasSession()
    var boxSession = CanvasSession()

    figureSession.drag(from: Point(x: 50, y: 320), through: path, of: withFigure)
    boxSession.drag(from: Point(x: 50, y: 320), through: path, of: withBox)

    #expect(figureSession.guides == boxSession.guides)
    #expect(!figureSession.guides.isEmpty)
    let figureMove = try FigureSample.stored("m", in: figureSession.shown(withFigure)).position
    let boxMove = try TextSample.shape("m", in: boxSession.shown(withBox)).position
    #expect(figureMove == boxMove)
  }

  @Test
  func `aligning a figure with a box lines its card up with the box`() throws {
    let diagram = try FigureSample.diagram()
    let scene = DragSample.scene(of: diagram)
    let session = try FigureSample.session(selecting: ["b", "g"], of: diagram)

    let edits = session.alignment(.left, on: scene, of: diagram)

    let after = try diagram.applying(edits)
    #expect(try FigureSample.stored("g", in: after).position == DiagramPosition(
      point: Point(x: 200, y: 300),
      isPlacedByPerson: true,
    ))
    #expect(try TextSample.shape("b", in: after).position == TextSample.shape("b", in: diagram)
      .position)
    #expect(try FigureSample.undoesExactly(edits, on: diagram))
  }

  @Test
  func `distributing counts a figure's card among what it spaces out`() throws {
    let diagram = try FigureSample.diagram()
    let scene = DragSample.scene(of: diagram)
    let session = try FigureSample.session(selecting: ["a", "note-1", "g"], of: diagram)

    let edits = session.distribution(.vertical, on: scene, of: diagram)

    let after = try diagram.applying(edits)
    #expect(try TextSample.note("note-1", in: after).position?.point == Point(x: 0, y: 153.5))
    #expect(try FigureSample.stored("g", in: after).position == FigureSample
      .stored("g", in: diagram).position)
  }
}
