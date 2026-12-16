import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Deleting, copying, pasting, ordering and tidying with figures.
struct CanvasSessionFigureEditingTests {
  @Test
  func `deleting a figure removes it and nothing else, and undoes exactly`() throws {
    let diagram = try FigureSample.diagram()
    let scene = DragSample.scene(of: diagram)
    let session = try FigureSample.session(selecting: ["f"], of: diagram)

    let edits = session.deletion(on: scene, of: diagram)

    #expect(try edits == [.remove(Sample.identifier("f"))])
    let after = try diagram.applying(edits)
    #expect(after.figures.map(\.id.rawValue) == ["g"])
    #expect(after.shapes == diagram.shapes)
    #expect(after.connectors == diagram.connectors)
    #expect(after.notes == diagram.notes)
    #expect(try FigureSample.undoesExactly(edits, on: diagram))
  }

  @Test
  func `deleting a figure with a box removes both and pins what has no place`() throws {
    let diagram = try FigureSample.diagram(extra: [FigureSample.figure("h")])
    let scene = DragSample.scene(of: diagram)
    let session = try FigureSample.session(selecting: ["a", "g"], of: diagram)

    let edits = session.deletion(on: scene, of: diagram)

    let card = try FigureSample.card(of: "h", in: scene)
    #expect(try edits == [
      .remove(Sample.identifier("a")),
      .remove(Sample.identifier("g")),
      .move(
        Sample.identifier("h"),
        to: DiagramPosition(point: card.origin, isPlacedByPerson: false),
      ),
    ])
    #expect(try FigureSample.undoesExactly(edits, on: diagram))
  }

  @Test
  func `copying a figure takes it whole at the place it is drawn`() throws {
    let diagram = try FigureSample.diagram(extra: [FigureSample.figure("h", title: "Later")])
    let scene = DragSample.scene(of: diagram)
    let session = try FigureSample.session(selecting: ["h"], of: diagram)

    let fragment = try #require(session.copying(on: scene, of: diagram))

    var expected = try FigureSample.stored("h", in: diagram)
    expected.position = try DiagramPosition(
      point: FigureSample.card(of: "h", in: scene).origin,
      isPlacedByPerson: false,
    )
    #expect(fragment.diagram.figures == [expected])
    #expect(fragment.diagram.shapes.isEmpty)
    #expect(fragment.diagram.notes.isEmpty)
  }

  @Test(arguments: [("Flow", "flow"), ("", "mermaid-1")])
  func `pasting a figure adds an equal one under a new free id at the usual offset`(
    title: String,
    identifier: String,
  ) throws {
    let figure = try FigureSample.figure("f", title: title, at: Point(x: 400, y: 0))
    let diagram = try FigureSample.alone([figure])
    let scene = DragSample.scene(of: diagram)
    var session = try FigureSample.session(selecting: ["f"], of: diagram)
    let fragment = try #require(session.copying(on: scene, of: diagram))

    let edits = fragment.pasting(into: diagram, on: scene, step: 1)
    session.pasted(edits)

    var expected = figure
    expected.id = try Sample.identifier(identifier)
    expected.position = DiagramPosition(point: Point(x: 420, y: 20), isPlacedByPerson: true)
    #expect(edits == [.addFigure(expected)])
    #expect(try session.selection == [Sample.identifier(identifier)])
    #expect(try FigureSample.undoesExactly(edits, on: diagram))
  }

  @Test
  func `a second paste of a figure lands a further offset on, under another new id`() throws {
    let diagram = try FigureSample.diagram()
    let scene = DragSample.scene(of: diagram)
    let session = try FigureSample.session(selecting: ["f"], of: diagram)
    let fragment = try #require(session.copying(on: scene, of: diagram))
    let first = try diagram.applying(fragment.pasting(into: diagram, on: scene, step: 1))

    let edits = fragment.pasting(into: first, on: DragSample.scene(of: first), step: 2)

    guard case let .addFigure(pasted) = edits.first else {
      Issue.record("The paste adds no figure.")
      return
    }
    #expect(pasted.id.rawValue == "flow-2")
    #expect(pasted.position?.point == Point(x: 440, y: 40))
  }

  @Test
  func `cutting a figure copies it and its deletion removes it`() throws {
    let diagram = try FigureSample.diagram()
    let scene = DragSample.scene(of: diagram)
    let session = try FigureSample.session(selecting: ["g"], of: diagram)

    let fragment = session.copying(on: scene, of: diagram)
    let edits = session.deletion(on: scene, of: diagram)

    #expect(fragment?.diagram.figures.map(\.id.rawValue) == ["g"])
    #expect(try diagram.applying(edits).figures.map(\.id.rawValue) == ["f"])
  }

  @Test(arguments: [(OrderMove.front, ["g", "f"]), (.back, ["g", "f"])])
  func `bringing a figure to the front or sending it back reorders the figures`(
    move: OrderMove,
    order: [String],
  ) throws {
    let diagram = try FigureSample.diagram()
    let scene = DragSample.scene(of: diagram)
    let session = try FigureSample.session(selecting: [move == .front ? "f" : "g"], of: diagram)

    let edits = session.reordering(move, on: scene, of: diagram)

    let after = try diagram.applying(edits)
    #expect(after.figures.map(\.id.rawValue) == order)
    #expect(try FigureSample.undoesExactly(edits, on: diagram))
  }

  @Test
  func `tidying with nothing selected sends every placed figure back to auto-layout`() throws {
    let diagram = try FigureSample.diagram()
    let scene = DragSample.scene(of: diagram)

    let edits = CanvasSession().tidying(on: scene, of: diagram, measurer: FixedWidthMeasurer())

    let after = try diagram.applying(edits)
    #expect(after.figures.allSatisfy { $0.position == nil })
    #expect(try FigureSample.undoesExactly(edits, on: diagram))
  }

  @Test
  func `tidying selected boxes leaves a figure where it is, pinning one with no place`() throws {
    let diagram = try FigureSample.diagram(extra: [FigureSample.figure("h")])
    let scene = DragSample.scene(of: diagram)
    let session = try FigureSample.session(selecting: ["a", "b"], of: diagram)
    let card = try FigureSample.card(of: "h", in: scene)

    let edits = session.tidying(on: scene, of: diagram, measurer: FixedWidthMeasurer())

    let after = try diagram.applying(edits)
    #expect(try FigureSample.stored("f", in: after) == FigureSample.stored("f", in: diagram))
    #expect(try FigureSample.stored("h", in: after).position == DiagramPosition(
      point: card.origin,
      isPlacedByPerson: false,
    ))
  }

  @Test
  func `tidied boxes keep clear of a figure lying where their block would go`() throws {
    let diagram = try Diagram(
      title: "Tidy",
      direction: .down,
      shapes: [
        Sample.shape("a", at: Point(x: 0, y: 0)),
        Sample.shape("b", at: Point(x: 200, y: 0)),
      ],
      connectors: [Sample.connector("a--b", from: "a", to: "b")],
      notes: [],
      figures: [FigureSample.figure(
        "f",
        at: Point(x: 100, y: -100),
        size: Size(width: 96, height: 226),
      )],
    )
    let scene = DragSample.scene(of: diagram)
    let session = try FigureSample.session(selecting: ["a", "b"], of: diagram)
    let card = try FigureSample.card(of: "f", in: scene)

    let edits = session.tidying(on: scene, of: diagram, measurer: FixedWidthMeasurer())

    try #require(!edits.isEmpty)
    let after = try DragSample.scene(of: diagram.applying(edits))
    for name in ["a", "b"] {
      #expect(try !(DragSample.frame(of: name, in: after)).intersects(card), "\(name)")
    }
  }

  @Test
  func `a box inserted over a figure lands off its card`() throws {
    let diagram = try FigureSample.diagram()
    let scene = DragSample.scene(of: diagram)
    let card = try FigureSample.card(of: "f", in: scene)

    let insertion = try #require(
      CanvasSession().insertion(
        of: Sample.shape("new", size: Size(width: 100, height: 40)),
        around: card.center,
        on: scene,
        of: diagram,
        measurer: FixedWidthMeasurer(),
      ),
    )

    let after = try diagram.applying(insertion.edits)
    let frame = try DragSample.frame(of: "abc", in: DragSample.scene(of: after))
    #expect(!frame.intersects(card))
  }
}
