import CoreDiagram
import CoreGeometry

/// What to draw for a diagram: every shape, connector, note and figure as plain numbers.
public struct DiagramScene: Equatable, Hashable, Sendable {
  /// The shapes in drawing order: frames first, outermost before inner, then every other
  /// shape in diagram order.
  public var shapes: [SceneShape]

  /// The connectors in diagram order. Their lines and heads are drawn over the frames and
  /// under every other shape; their labels and badges are drawn over the shapes.
  public var connectors: [SceneConnector]

  /// The notes in diagram order, drawn over everything else.
  public var notes: [SceneNote]

  /// The figures in diagram order, drawn over the connectors' labels and under the notes.
  public var figures: [SceneFigure]

  /// The union of everything drawn: every shape's frame, every connector's line, heads and label,
  /// every badge, every note's card and pin, and every figure's card; nil when there is nothing.
  public var bounds: Rect?

  /// The selection box the person is drawing, in the scene's units, painted over everything;
  /// it may reach past the bounds and never changes them. Nil when no box is drawn.
  public var selectionBox: Rect?

  /// The resize handles of the one selected box, in the scene's units, painted over the
  /// rings; they never change the bounds. Empty unless the selection is exactly one box that
  /// can be resized.
  public var handles: [SceneHandle] = []

  /// The guides of a drag clicked into line, in the scene's units, painted over everything
  /// but the selection box; they never change the bounds. Empty unless a drag is snapped.
  public var guides: [SceneGuide] = []

  /// The way the diagram mainly flows, which picks the side a selected shape's dot stands
  /// out from.
  public var direction: FlowDirection = .down

  /// The dot of the one selected shape, pressed and dragged to draw an arrow from it, painted
  /// over the rings and the handles; it never changes the bounds. None unless the selection
  /// is exactly one shape.
  public var linkDot: SceneLinkDot?

  /// The arrow being drawn from a shape's dot, painted with the ring of a selected shape round
  /// its target; it never changes the bounds. None unless an arrow is being drawn.
  public var link: SceneLink?

  /// The system's text control over the item whose text is being edited in place; the painter
  /// still draws the text under it. It never changes the bounds. None unless a text is being
  /// edited.
  public var textEditor: SceneTextEditor?

  /// Creates a value from its shapes, connectors, notes, figures and bounds, flowing down, with no
  /// selection box, handles, dot or arrow being drawn.
  public init(
    shapes: [SceneShape],
    connectors: [SceneConnector],
    notes: [SceneNote],
    figures: [SceneFigure] = [],
    bounds: Rect?,
  ) {
    self.shapes = shapes
    self.connectors = connectors
    self.notes = notes
    self.figures = figures
    self.bounds = bounds
  }

  /// Works out where every shape, connector, note and figure of the diagram is drawn, measuring
  /// text with the measurer.
  public init(
    diagram: Diagram,
    measurer: some TextMeasuring,
  ) {
    let layout = ShapeFrames(
      diagram: diagram,
      measurer: measurer,
    )
    let nesting = ShapeNesting(diagram.shapes)
    let shapes = layout.drawingOrder.map { shape in
      SceneShape(
        laying: shape,
        in: layout.frame(of: shape),
        isResizable: !nesting.isWrapping(shape) && shape.form != .textOnly,
        measurer: measurer,
      )
    }
    let laidConnectors = Self.connectors(
      of: diagram,
      in: layout,
      measurer: measurer,
    )
    let connectors = laidConnectors.map(\.connector)
    let notes = Self.notes(
      of: diagram,
      pinnedTo: Self.pinTargets(of: diagram, in: layout, connectors: laidConnectors),
      shapes: shapes,
      connectors: connectors,
      measurer: measurer,
    )

    let figures = Self.laidFigures(of: diagram, under: Self.bounds(of: shapes, connectors, notes))

    self.init(
      shapes: shapes,
      connectors: connectors,
      notes: notes,
      figures: figures,
      bounds: Self.bounds(of: shapes, connectors, notes, figures),
    )
    direction = diagram.direction
  }

  /// The union of everything drawn; nil when there is nothing.
  static func bounds(
    of shapes: [SceneShape],
    _ connectors: [SceneConnector],
    _ notes: [SceneNote],
    _ figures: [SceneFigure] = [],
  ) -> Rect? {
    let frames = shapes.flatMap { shape in
      [shape.frame] + [shape.badge?.frame].compactMap(\.self)
    } + connectors.flatMap(\.drawnFrames) + notes.flatMap(\.drawnFrames) + figures.map(\.frame)

    var bounds: Rect?
    for frame in frames {
      bounds = bounds?.union(frame) ?? frame
    }
    return bounds
  }
}
