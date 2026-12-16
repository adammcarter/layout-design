import CoreGeometry

/// One change to a diagram, made through `Diagram.applying(_:)`.
public enum DiagramEdit: Equatable, Sendable {
  /// Gives the diagram a new title.
  case setTitle(String)

  /// Gives the diagram a new flow direction.
  case setDirection(FlowDirection)

  /// Adds a shape after every other shape; its id must be free.
  case addShape(DiagramShape)

  /// Adds a connector after every other connector; its id must be free.
  case addConnector(DiagramConnector)

  /// Adds a note after every other note; its id must be free.
  case addNote(DiagramNote)

  /// Adds a figure after every other figure; its id must be free.
  case addFigure(DiagramFigure)

  /// Adds a shape at a place among the shapes, from 0 for the first to the count of shapes
  /// for the last; its id must be free.
  case insertShape(
    DiagramShape,
    place: Int,
  )

  /// Adds a connector at a place among the connectors, as `insertShape` does.
  case insertConnector(
    DiagramConnector,
    place: Int,
  )

  /// Adds a note at a place among the notes, as `insertShape` does.
  case insertNote(
    DiagramNote,
    place: Int,
  )

  /// Adds a figure at a place among the figures, as `insertShape` does.
  case insertFigure(
    DiagramFigure,
    place: Int,
  )

  /// Replaces the shape with the same id, keeping its place among the shapes.
  case changeShape(DiagramShape)

  /// Replaces the connector with the same id, keeping its place among the connectors.
  case changeConnector(DiagramConnector)

  /// Replaces the note with the same id, keeping its place among the notes.
  case changeNote(DiagramNote)

  /// Replaces the figure with the same id, keeping its place among the figures: its title,
  /// notation, source, size and position all become the given figure's.
  case changeFigure(DiagramFigure)

  /// Puts a shape, a note or a figure at a position; none sends it back to auto-layout.
  case move(
    ItemIdentifier,
    to: DiagramPosition?,
  )

  /// Gives a shape a size; none means it fits its text again. A figure's size changes through
  /// `changeFigure`.
  case resize(
    ItemIdentifier,
    to: Size?,
  )

  /// Removes a shape, a connector, a note or a figure, together with what cannot stand
  /// without it.
  case remove(ItemIdentifier)

  /// Moves a shape, a connector, a note or a figure to a place in its own list, from 0 for the
  /// first to the count less one for the last; every other item keeps its order. Nothing else
  /// about the item changes.
  case reorder(
    ItemIdentifier,
    place: Int,
  )
}
