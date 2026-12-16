/// What can go wrong when a diagram is read or changed.
public enum DiagramError: Error, Equatable, Sendable {
  /// The text is not a well-formed item identifier; it carries the refused text as given.
  case invalidIdentifier(String)

  /// The text is not a well-formed preset name; it carries the refused text as given.
  case invalidPresetName(String)

  /// The text is not a well-formed figure notation; it carries the refused text as given.
  case invalidFigureNotation(String)

  /// The identifier is used by more than one item.
  case duplicateIdentifier(ItemIdentifier)

  /// The connector's end names no item in the diagram.
  case connectorEndNotFound(
    connector: ItemIdentifier,
    end: ItemIdentifier,
  )

  /// The connector's end names a connector, a note or a figure, not a shape.
  case connectorEndNotAShape(
    connector: ItemIdentifier,
    end: ItemIdentifier,
  )

  /// The shape's container names no shape in the diagram.
  case containerNotFound(
    shape: ItemIdentifier,
    container: ItemIdentifier,
  )

  /// The shape's container is a shape that is not a frame.
  case containerNotAFrame(
    shape: ItemIdentifier,
    container: ItemIdentifier,
  )

  /// Following containers upward from the shape comes back to it.
  case containerLoop(shape: ItemIdentifier)

  /// The note is pinned to an item that is not in the diagram.
  case noteTargetNotFound(
    note: ItemIdentifier,
    target: ItemIdentifier,
  )

  /// The note is pinned to a note.
  case noteTargetIsANote(
    note: ItemIdentifier,
    target: ItemIdentifier,
  )

  /// The note is pinned to a figure.
  case noteTargetIsAFigure(
    note: ItemIdentifier,
    target: ItemIdentifier,
  )

  /// The figure's source is empty or only white space.
  case figureSourceBlank(ItemIdentifier)

  /// The figure's source has more than `Diagram.maximumFigureSourceLength` UTF-16 units.
  case figureSourceTooLong(ItemIdentifier)

  /// The figure's title has more than `Diagram.maximumFigureTitleLength` UTF-16 units.
  case figureTitleTooLong(ItemIdentifier)

  /// The diagram has more than `Diagram.maximumFigureCount` figures; it carries how many.
  case tooManyFigures(count: Int)

  /// The shape is text only but has no title.
  case textOnlyShapeWithoutTitle(ItemIdentifier)

  /// One of the item's stored numbers is not finite or is out of its range.
  case numberOutOfRange(
    item: ItemIdentifier,
    field: NumberField,
  )

  /// The edit names an item that is not in the diagram.
  case itemNotFound(ItemIdentifier)

  /// The edit names an item of a sort it cannot change: a move names a connector, a resize
  /// names a connector, a note or a figure, or a change names an item of another sort.
  case wrongSortOfItem(ItemIdentifier)

  /// The edit adds the item at a place its list does not have: below the first, or past the
  /// last plus one.
  case placeOutOfRange(
    item: ItemIdentifier,
    place: Int,
  )
}
