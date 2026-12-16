import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// A named batch of edits made on the figure sample, for tests that take each in turn.
struct FigureBatch: Sendable, CustomTestStringConvertible {
  let testDescription: String
  let makeEdits: @Sendable () throws -> [DiagramEdit]
}

/// A figure rides through the history and through changes from outside untouched, and its own
/// edits undo and redo exactly.
struct CanvasHistoryFigureTests {
  private static func figure(
    _ id: String,
    source: String = "a -> b",
  ) throws -> DiagramFigure {
    try DiagramFigure(
      id: Sample.identifier(id),
      title: "",
      notation: FigureNotation(validating: "sketch"),
      source: source,
      position: nil,
      size: Size(width: 200, height: 120),
    )
  }

  /// Boxes `a` and `b`, and the figures `f` and `g`.
  private static func diagram() throws -> Diagram {
    try Diagram(
      title: "Figures",
      direction: .down,
      shapes: [Sample.shape("a"), Sample.shape("b")],
      connectors: [],
      notes: [],
      figures: [figure("f"), figure("g")],
    )
  }

  static let batches: [FigureBatch] = [
    FigureBatch(testDescription: "an added figure") {
      try [.addFigure(figure("h"))]
    },
    FigureBatch(testDescription: "a changed figure") {
      try [.changeFigure(figure("f", source: "changed"))]
    },
    FigureBatch(testDescription: "a moved figure") {
      try [
        .move(
          Sample.identifier("g"),
          to: DiagramPosition(point: Point(x: 1, y: 2), isPlacedByPerson: true),
        ),
      ]
    },
    FigureBatch(testDescription: "a removed figure") {
      try [.remove(Sample.identifier("f"))]
    },
    FigureBatch(testDescription: "a reordered figure") {
      try [.reorder(Sample.identifier("g"), place: 0)]
    },
    FigureBatch(testDescription: "a removed shape and a changed figure") {
      try [.remove(Sample.identifier("a")), .changeFigure(figure("f", source: "changed"))]
    },
  ]

  @Test(arguments: batches)
  func `a figure edit undoes and redoes exactly`(batch: FigureBatch) throws {
    let edits = try batch.makeEdits()
    let before = try Self.diagram()
    let after = try before.applying(edits)
    var history = CanvasHistory()
    history.record(edits, on: before, as: .insert)

    let handedBack = history.undo()
    let undoing = try #require(handedBack)
    let undone = try undoing.applied(to: after)
    history.confirm()
    let handedForward = history.redo()
    let redoing = try #require(handedForward)
    let redone = try redoing.applied(to: undone)

    #expect(after != before)
    #expect(undone == before)
    #expect(redone == after)
  }

  @Test
  func `a shape edit keeps the figures as they were`() throws {
    let before = try Self.diagram()

    let after = try before.applying([.changeShape(Sample.shape("a", title: "Renamed"))])

    #expect(after.figures == before.figures)
  }

  @Test
  func `a change from outside keeps the figures, holding each where it was drawn`() throws {
    let before = try Self.diagram()
    let drawn = DragSample.scene(of: before).figures.map(\.frame.origin)

    let after = try before.applyingFromOutside(
      [.changeShape(Sample.shape("b", title: "Renamed"))],
      measurer: FixedWidthMeasurer(),
    )

    let held = zip(before.figures, drawn).map { figure, origin in
      var held = figure
      held.position = DiagramPosition(point: origin, isPlacedByPerson: false)
      return held
    }
    #expect(drawn.count == 2)
    #expect(after.figures == held)
  }
}
