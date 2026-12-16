import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Selecting a figure, and what a figure never takes: handles, a dot, an arrow, a pin or a text
/// edit.
struct CanvasSessionFigureSelectingTests {
  private static func identifiers(_ names: [String]) throws -> Set<ItemIdentifier> {
    try Set(names.map(Sample.identifier))
  }

  @Test
  func `a click on a figure's card selects only it`() throws {
    let diagram = try FigureSample.diagram()
    let scene = DragSample.scene(of: diagram)
    var session = try FigureSample.session(selecting: ["a"], of: diagram)

    session.click(at: Point(x: 410, y: 160), on: scene, of: diagram)

    #expect(try session.selection == (Self.identifiers(["f"])))
  }

  @Test
  func `a shift-click on a figure adds it, and a second one takes it away`() throws {
    let diagram = try FigureSample.diagram()
    let scene = DragSample.scene(of: diagram)
    var session = try FigureSample.session(selecting: ["a", "g"], of: diagram)

    #expect(try session.selection == (Self.identifiers(["a", "g"])))

    try session.click(
      at: FigureSample.middle(of: "g", in: scene),
      extending: true,
      on: scene,
      of: diagram,
    )

    #expect(try session.selection == (Self.identifiers(["a"])))
  }

  @Test
  func `a click on empty canvas leaves no figure selected`() throws {
    let diagram = try FigureSample.diagram()
    let scene = DragSample.scene(of: diagram)
    var session = try FigureSample.session(selecting: ["f"], of: diagram)

    session.click(at: Point(x: 350, y: 250), on: scene, of: diagram)

    #expect(session.selection.isEmpty)
  }

  @Test
  func `a selection box over part of a figure's card takes it`() throws {
    let diagram = try FigureSample.diagram()
    var session = CanvasSession()

    session.drop(
      from: Point(x: 350, y: 250),
      through: [Point(x: 380, y: 270), Point(x: 420, y: 320)],
      of: diagram,
    )

    #expect(try session.selection == (Self.identifiers(["g"])))
  }

  @Test
  func `select all takes every figure with everything else`() throws {
    let diagram = try FigureSample.diagram()
    var session = CanvasSession()

    session.selectAll(in: DragSample.scene(of: diagram))

    #expect(try session.selection == (Self.identifiers(["a", "b", "a--b", "note-1", "f", "g"])))
  }

  @Test
  func `select all on a diagram of only figures takes them`() throws {
    let diagram = try FigureSample.alone([
      FigureSample.figure("f"),
      FigureSample.figure("g", at: Point(x: 0, y: 400)),
    ])
    var session = CanvasSession()

    session.selectAll(in: DragSample.scene(of: diagram))

    #expect(try session.selection == (Self.identifiers(["f", "g"])))
  }

  @Test
  func `a note's card over a figure is hit first, and the figure before a box under it`() throws {
    let diagram = try FigureSample.diagram().applying([
      .addShape(Sample.box("under", x: 420, y: 40)),
      .addNote(Sample.note("over", at: Point(x: 500, y: 100))),
    ])
    let scene = DragSample.scene(of: diagram)

    #expect(scene.item(at: Point(x: 450, y: 60))?.rawValue == "f")
    #expect(scene.item(at: Point(x: 510, y: 110))?.rawValue == "over")
  }

  @Test
  func `keeping up with the diagram keeps a figure selected while it is there`() throws {
    let diagram = try FigureSample.diagram()
    var session = try FigureSample.session(selecting: ["f", "a"], of: diagram)

    session.follow(diagram)
    #expect(try session.selection == (Self.identifiers(["f", "a"])))

    try session.follow(diagram.applying([.remove(Sample.identifier("f"))]))
    #expect(try session.selection == (Self.identifiers(["a"])))
  }

  @Test
  func `a selected figure has no resize handles and no dot`() throws {
    let scene = try DragSample.scene(of: FigureSample.diagram())

    let marked = try scene.selecting(Self.identifiers(["f"]))

    #expect(marked.handles.isEmpty)
    #expect(marked.linkDot == nil)
  }

  @Test
  func `an arrow let go over a figure is never saved, though one over a box is`() throws {
    let diagram = try FigureSample.diagram()
    let scene = DragSample.scene(of: diagram)
    var onFigure = CanvasSession()
    onFigure.linkTemplate = try Sample.connector("x", from: "a", to: "b")
    var onBox = onFigure

    try onFigure.dropLink(from: "a", at: FigureSample.middle(of: "f", in: scene), of: diagram)
    try onBox.dropLink(from: "a", at: FigureSample.middle(of: "b", in: scene), of: diagram)

    #expect(onFigure.edits(on: diagram).isEmpty)
    #expect(!onBox.edits(on: diagram).isEmpty)
  }

  @Test
  func `an arrow drawn over a figure finds no target there, though over a box it does`(
  ) throws {
    let diagram = try FigureSample.diagram()
    let scene = DragSample.scene(of: diagram)
    var onFigure = CanvasSession()
    var onBox = CanvasSession()

    try onFigure.link(from: "a", through: [FigureSample.middle(of: "f", in: scene)], of: diagram)
    try onBox.link(from: "a", through: [FigureSample.middle(of: "b", in: scene)], of: diagram)

    #expect(onFigure.link != nil)
    #expect(onFigure.link?.target == nil)
    #expect(try onBox.link?.target == (Sample.identifier("b")))
  }

  @Test
  func `a double-click on a figure starts no text edit`() throws {
    let diagram = try FigureSample.diagram()
    let scene = DragSample.scene(of: diagram)
    var session = CanvasSession()

    try session.handle(
      .doubleClicked(point: FigureSample.middle(of: "f", in: scene), slop: CanvasSession.slop),
      on: scene,
      of: diagram,
    )
    try session.beginTextEdit(of: Sample.identifier("g"), on: scene, of: diagram)

    #expect(session.textEdit == nil)
    #expect(!session.isEditingText)
  }

  @Test
  func `a note inserted with a figure selected is free, not pinned to it`() throws {
    let diagram = try FigureSample.diagram()
    let scene = DragSample.scene(of: diagram)
    let session = try FigureSample.session(selecting: ["f"], of: diagram)

    let insertion = try #require(
      session.noteInsertion(
        of: Sample.note("note-9"),
        around: Point(x: 900, y: 900),
        on: scene,
        of: diagram,
        measurer: FixedWidthMeasurer(),
      ),
    )

    guard case let .addNote(note) = insertion.edits.first else {
      Issue.record("The insertion adds no note first.")
      return
    }
    #expect(note.pinnedTo == nil)
  }

  @Test
  func `a note dropped on a figure stays free`() throws {
    let diagram = try FigureSample.diagram()
    let scene = DragSample.scene(of: diagram)
    let start = try TextSample.middle(of: "note-1", in: scene)
    var session = CanvasSession()

    try session.drop(from: start, through: [FigureSample.middle(of: "f", in: scene)], of: diagram)

    let shown = session.shown(diagram)
    #expect(try TextSample.note("note-1", in: shown).pinnedTo == nil)
    #expect(try TextSample.note("note-1", in: shown).position != TextSample.note(
      "note-1",
      in: diagram,
    ).position)
  }
}
