import CoreDiagram

public extension CanvasSession {
  /// The batch that brings the selection to the front, or sends it to the back, of the stored
  /// diagram drawn as the scene: the selected shapes, with every shape a selected group holds at
  /// any depth, go after every other shape, or before it, keeping their own order; likewise the
  /// selected connectors among the connectors, the selected notes among the notes and the selected
  /// figures among the figures. One reorder for each item that goes, then, so that nothing moves by
  /// itself, one move for every shape and note with no saved place, where the scene drew it, not
  /// placed by a person.
  ///
  /// The scene draws frames first, outer before inner, then every other shape, each in the
  /// diagram's order, so a box is always drawn in front of the groups that hold it. Empty when what
  /// is drawn over what would not change: the frames among themselves, the other shapes among
  /// themselves, the connectors, the notes and the figures. Empty whenever the session is not at
  /// rest.
  func reordering(
    _ move: OrderMove,
    on scene: DiagramScene,
    of diagram: Diagram,
  ) -> [DiagramEdit] {
    guard isAtRest else {
      return []
    }

    let nesting = ShapeNesting(diagram.shapes)
    let shapes = diagram.shapes.map(\.id)
    let movedShapes = Set(shapes.filter { shape in
      !nesting.holders(of: shape).isDisjoint(with: selection)
    })
    let frames = Set(diagram.shapes.filter { $0.form == .frame }.map(\.id))
    let shapeOrder = Self.order(shapes, moving: movedShapes, move)
    let isBox = { (shape: ItemIdentifier) in
      !frames.contains(shape)
    }
    let isShown = shapeOrder.filter(frames.contains) != shapes.filter(frames.contains)
      || shapeOrder.filter(isBox) != shapes.filter(isBox)

    let connectors = diagram.connectors.map(\.id)
    let notes = diagram.notes.map(\.id)
    let connectorOrder = Self.order(connectors, moving: selection, move)
    let noteOrder = Self.order(notes, moving: selection, move)
    let figures = diagram.figures.map(\.id)
    let figureOrder = Self.order(figures, moving: selection, move)
    var reorders: [DiagramEdit] = []
    if isShown {
      reorders += Self.reorders(of: shapes, moving: movedShapes, move)
    }
    if connectorOrder != connectors {
      reorders += Self.reorders(of: connectors, moving: selection, move)
    }
    if noteOrder != notes {
      reorders += Self.reorders(of: notes, moving: selection, move)
    }
    if figureOrder != figures {
      reorders += Self.reorders(of: figures, moving: selection, move)
    }
    guard !reorders.isEmpty else {
      return []
    }

    return reorders + UnplacedPins.edits(on: diagram, origins: Self.origins(in: scene))
  }
}

extension CanvasSession {
  /// The list with the moving items after every other item, or before, each part in its order.
  static func order(
    _ items: [ItemIdentifier],
    moving: Set<ItemIdentifier>,
    _ move: OrderMove,
  ) -> [ItemIdentifier] {
    let moved = items.filter(moving.contains)
    let kept = items.filter { item in
      !moving.contains(item)
    }
    return move == .front ? kept + moved : moved + kept
  }

  /// The reorders that give the list that order: to the front, each moving item in turn to the
  /// last place; to the back, each in turn from the last to the first place.
  private static func reorders(
    of items: [ItemIdentifier],
    moving: Set<ItemIdentifier>,
    _ move: OrderMove,
  ) -> [DiagramEdit] {
    let moved = items.filter(moving.contains)
    switch move {
    case .front:
      return moved.map { item in
        .reorder(item, place: items.count - 1)
      }
    case .back:
      return moved.reversed().map { item in
        .reorder(item, place: 0)
      }
    }
  }
}
