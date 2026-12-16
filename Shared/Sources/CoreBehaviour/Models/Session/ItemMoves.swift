import CoreDiagram
import CoreGeometry

/// Shapes, notes and figures moved, each by an offset of its own, from where the scene drew them,
/// and the batch that saves it with nothing else moving by itself. A drag moves everything it drags
/// by one travel; the Arrange menu's align and distribute give each item its own.
struct ItemMoves {
  /// How far each moved shape, note or figure goes. A frame among them takes every shape it holds
  /// along by its offset; a connector among them moves nothing, since it follows its shapes.
  let offsets: [ItemIdentifier: Point]

  /// Every shape's frame origin and every note's and figure's card origin where the scene drew
  /// them.
  let origins: [ItemIdentifier: Point]

  /// The batch that puts the moved shapes, notes and figures where their offsets take them, placed
  /// by the person, and pins everything else, so that nothing moves by itself: one move per shape
  /// in the diagram's order, then one per note, then one per figure. A figure moves by its own
  /// offset only. A shape moves by the offset of the nearest of itself and the frames that hold it
  /// that has one. Every other shape, note and figure with no saved place is held where it was
  /// drawn, not placed by a person. A note on a shape that moves travels with it by the same offset
  /// and keeps whether a person placed it; so does a note on a connector whose two ends move by the
  /// same offset, and one whose ends move apart holds still. A frame that wraps what it holds gets
  /// no move of its own. An item the diagram no longer has, or one the origins do not have, is left
  /// out.
  func edits(on diagram: Diagram) -> [DiagramEdit] {
    let nesting = ShapeNesting(diagram.shapes)
    return shapeEdits(on: diagram, nesting: nesting) + noteEdits(on: diagram, nesting: nesting)
      + figureEdits(on: diagram)
  }

  /// The moves of the figures moved themselves and of the figures held still.
  private func figureEdits(on diagram: Diagram) -> [DiagramEdit] {
    diagram.figures.compactMap { figure in
      guard let origin = origins[figure.id] else {
        return nil
      }

      if let offset = offsets[figure.id] {
        return .move(
          figure.id,
          to: DiagramPosition(point: Self.moved(origin, by: offset), isPlacedByPerson: true),
        )
      }

      guard figure.position == nil else {
        return nil
      }

      return .move(figure.id, to: DiagramPosition(point: origin, isPlacedByPerson: false))
    }
  }

  /// The offset the shape moves by: that of the nearest of itself and the frames that hold it
  /// that has one; none when it was not drawn or nothing carries it.
  private func offset(
    of shape: ItemIdentifier,
    in nesting: ShapeNesting,
  ) -> Point? {
    guard origins[shape] != nil else {
      return nil
    }

    return nesting.chain(of: shape).lazy.compactMap { offsets[$0] }.first
  }

  /// The moves of the shapes that move and of the shapes held still.
  private func shapeEdits(
    on diagram: Diagram,
    nesting: ShapeNesting,
  ) -> [DiagramEdit] {
    diagram.shapes.compactMap { shape in
      guard !nesting.isWrapping(shape), let origin = origins[shape.id] else {
        return nil
      }

      if let offset = offset(of: shape.id, in: nesting) {
        return .move(
          shape.id,
          to: DiagramPosition(point: Self.moved(origin, by: offset), isPlacedByPerson: true),
        )
      }

      guard shape.position == nil else {
        return nil
      }

      return .move(shape.id, to: DiagramPosition(point: origin, isPlacedByPerson: false))
    }
  }

  /// The moves of the notes moved themselves, of the notes that travel with their item, and of
  /// the notes held still.
  private func noteEdits(
    on diagram: Diagram,
    nesting: ShapeNesting,
  ) -> [DiagramEdit] {
    let shapes = Set(diagram.shapes.map(\.id))
    var ends: [ItemIdentifier: (from: ItemIdentifier, to: ItemIdentifier)] = [:]
    for connector in diagram.connectors {
      ends[connector.id] = (connector.from, connector.to)
    }
    let travel = { (item: ItemIdentifier) -> Point? in
      if let end = ends[item] {
        let from = offset(of: end.from, in: nesting)
        return from == offset(of: end.to, in: nesting) ? from : nil
      }
      return shapes.contains(item) ? offset(of: item, in: nesting) : nil
    }

    return diagram.notes.compactMap { note in
      guard let origin = origins[note.id] else {
        return nil
      }

      if let offset = offsets[note.id] {
        return .move(
          note.id,
          to: DiagramPosition(point: Self.moved(origin, by: offset), isPlacedByPerson: true),
        )
      }

      if let item = note.pinnedTo, let offset = travel(item) {
        let byPerson = note.position?.isPlacedByPerson ?? false
        return .move(
          note.id,
          to: DiagramPosition(point: Self.moved(origin, by: offset), isPlacedByPerson: byPerson),
        )
      }

      guard note.position == nil else {
        return nil
      }

      return .move(note.id, to: DiagramPosition(point: origin, isPlacedByPerson: false))
    }
  }

  /// The point moved by the offset.
  private static func moved(
    _ origin: Point,
    by offset: Point,
  ) -> Point {
    Point(x: origin.x + offset.x, y: origin.y + offset.y)
  }
}
