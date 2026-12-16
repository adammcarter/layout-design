import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Diagrams holding figures, and where their cards are drawn.
enum FigureSample {
  /// A figure in the mermaid notation, at the point placed by a person, or waiting for auto-layout
  /// with none.
  static func figure(
    _ id: String,
    title: String = "",
    source: String = "graph TD; a --> b",
    at point: Point? = nil,
    size: Size = Size(width: 200, height: 120),
  ) throws -> DiagramFigure {
    try DiagramFigure(
      id: Sample.identifier(id),
      title: title,
      notation: FigureNotation(validating: "mermaid"),
      source: source,
      position: point.map { point in
        DiagramPosition(point: point, isPlacedByPerson: true)
      },
      size: size,
    )
  }

  /// Boxes `a` at the origin and `b` at (200, 0), 100 by 40, joined by `a--b` labelled "calls"; the
  /// free note `note-1` at (0, 200); the figure `f` titled "Flow", 200 by 120, at (400, 0), its
  /// card 224 by 168; and the untitled figure `g`, 100 by 60, at (400, 300), its card 124 by 84.
  /// Everything is placed by a person.
  static func diagram(extra figures: [DiagramFigure] = []) throws -> Diagram {
    try Diagram(
      title: "Figures",
      direction: .down,
      shapes: [Sample.box("a", x: 0), Sample.box("b", x: 200)],
      connectors: [Sample.connector("a--b", from: "a", to: "b", label: "calls")],
      notes: [Sample.note("note-1", at: Point(x: 0, y: 200))],
      figures: [
        figure("f", title: "Flow", at: Point(x: 400, y: 0)),
        figure("g", at: Point(x: 400, y: 300), size: Size(width: 100, height: 60)),
      ] + figures,
    )
  }

  /// A diagram of only the figures.
  static func alone(_ figures: [DiagramFigure]) throws -> Diagram {
    try Diagram(
      title: "Figures",
      direction: .down,
      shapes: [],
      connectors: [],
      notes: [],
      figures: figures,
    )
  }

  /// The named figure in the scene.
  static func figure(
    _ name: String,
    in scene: DiagramScene,
  ) throws -> SceneFigure {
    try #require(scene.figures.first { $0.id.rawValue == name })
  }

  /// The named figure's card in the scene.
  static func card(
    of name: String,
    in scene: DiagramScene,
  ) throws -> Rect {
    try figure(name, in: scene).frame
  }

  /// The named figure in the diagram.
  static func stored(
    _ name: String,
    in diagram: Diagram,
  ) throws -> DiagramFigure {
    try #require(diagram.figures.first { $0.id.rawValue == name })
  }

  /// A session with the named items selected, by a click on the middle of the first and
  /// Shift-clicks on the rest: a figure's card, a shape's frame or a note's card.
  static func session(
    selecting names: [String],
    of diagram: Diagram,
  ) throws -> CanvasSession {
    let scene = DragSample.scene(of: diagram)
    var session = CanvasSession()
    for (index, name) in names.enumerated() {
      try session.click(
        at: middle(of: name, in: scene),
        extending: index > 0,
        on: scene,
        of: diagram,
      )
    }
    return session
  }

  /// The middle of the named figure's card, or of a shape's frame or a note's card.
  static func middle(
    of name: String,
    in scene: DiagramScene,
  ) throws -> Point {
    if let figure = scene.figures.first(where: { $0.id.rawValue == name }) {
      return figure.frame.center
    }
    return try TextSample.middle(of: name, in: scene)
  }

  /// Whether the batch, applied to the diagram, is undone exactly by its reverse.
  static func undoesExactly(
    _ edits: [DiagramEdit],
    on diagram: Diagram,
  ) throws -> Bool {
    let after = try diagram.applying(edits)
    let reverse = try #require(try diagram.reversing(edits))
    return try after.applying(reverse) == diagram && after != diagram
  }
}
