import CoreDiagram
import CoreGeometry

/// The moves that hold every shape, note and figure with no saved place where it was, so that a
/// change to one item cannot re-arrange the rest: one saved position turns the scene from arranging
/// everything to landing what has none.
enum UnplacedPins {
  /// A move for every shape that does not wrap what it holds, every note and every figure, with no
  /// saved place, to where it was in the origins, not placed by a person; one the origins do not
  /// have is left out.
  static func edits(
    on diagram: Diagram,
    origins: [ItemIdentifier: Point],
  ) -> [DiagramEdit] {
    let nesting = ShapeNesting(diagram.shapes)
    let shapeEdits = diagram.shapes.compactMap { shape -> DiagramEdit? in
      guard !nesting.isWrapping(shape), shape.position == nil, let origin = origins[shape.id] else {
        return nil
      }

      return .move(shape.id, to: DiagramPosition(point: origin, isPlacedByPerson: false))
    }
    let noteEdits = diagram.notes.compactMap { note -> DiagramEdit? in
      guard note.position == nil, let origin = origins[note.id] else {
        return nil
      }

      return .move(note.id, to: DiagramPosition(point: origin, isPlacedByPerson: false))
    }
    let figureEdits = diagram.figures.compactMap { figure -> DiagramEdit? in
      guard figure.position == nil, let origin = origins[figure.id] else {
        return nil
      }

      return .move(figure.id, to: DiagramPosition(point: origin, isPlacedByPerson: false))
    }
    return shapeEdits + noteEdits + figureEdits
  }
}
