extension DiagramDraft {
  /// Moves the shape, connector, note or figure to the place in its own list, from 0 to the
  /// count less one; every other item keeps its order.
  mutating func reorder(
    _ identifier: ItemIdentifier,
    to place: Int,
  ) throws(DiagramError) {
    switch try sort(of: identifier) {
    case .shape:
      try Self.reorder(&shapes, from: shapeIndex(identifier), to: place, of: identifier)
    case .connector:
      try Self.reorder(&connectors, from: connectorIndex(identifier), to: place, of: identifier)
    case .note:
      try Self.reorder(&notes, from: noteIndex(identifier), to: place, of: identifier)
    case .figure:
      try Self.reorder(&figures, from: figureIndex(identifier), to: place, of: identifier)
    }
  }

  /// The place of the shape, connector, note or figure in its own list.
  func place(of identifier: ItemIdentifier) throws(DiagramError) -> Int {
    switch try sort(of: identifier) {
    case .shape:
      try shapeIndex(identifier)
    case .connector:
      try connectorIndex(identifier)
    case .note:
      try noteIndex(identifier)
    case .figure:
      try figureIndex(identifier)
    }
  }

  /// Takes the item at the index out of the list and puts it back at the place.
  private static func reorder(
    _ items: inout [some Any],
    from index: Int,
    to place: Int,
    of identifier: ItemIdentifier,
  ) throws(DiagramError) {
    guard items.indices.contains(place) else {
      throw .placeOutOfRange(item: identifier, place: place)
    }

    let item = items.remove(at: index)
    items.insert(item, at: place)
  }
}
