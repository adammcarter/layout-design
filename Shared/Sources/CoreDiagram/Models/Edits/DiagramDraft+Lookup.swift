extension DiagramDraft {
  func sort(of identifier: ItemIdentifier) throws(DiagramError) -> ItemSort {
    guard let sort = sorts[identifier] else {
      throw .itemNotFound(identifier)
    }

    return sort
  }

  func shapeIndex(_ identifier: ItemIdentifier) throws(DiagramError) -> Int {
    try index(
      of: identifier,
      sort: .shape,
      in: shapes,
      identifiedBy: \.id,
    )
  }

  func connectorIndex(_ identifier: ItemIdentifier) throws(DiagramError) -> Int {
    try index(
      of: identifier,
      sort: .connector,
      in: connectors,
      identifiedBy: \.id,
    )
  }

  func noteIndex(_ identifier: ItemIdentifier) throws(DiagramError) -> Int {
    try index(
      of: identifier,
      sort: .note,
      in: notes,
      identifiedBy: \.id,
    )
  }

  func figureIndex(_ identifier: ItemIdentifier) throws(DiagramError) -> Int {
    try index(
      of: identifier,
      sort: .figure,
      in: figures,
      identifiedBy: \.id,
    )
  }

  /// A container must exist when its shape is added or changed.
  func checkReferences(of shape: DiagramShape) throws(DiagramError) {
    if let container = shape.container, sorts[container] == nil {
      throw .containerNotFound(
        shape: shape.id,
        container: container,
      )
    }
  }

  /// Both ends must exist when the connector is added or changed.
  func checkReferences(of connector: DiagramConnector) throws(DiagramError) {
    for end in [connector.from, connector.to] where sorts[end] == nil {
      throw .connectorEndNotFound(
        connector: connector.id,
        end: end,
      )
    }
  }

  /// What a note is pinned to must exist when the note is added or changed.
  func checkReferences(of note: DiagramNote) throws(DiagramError) {
    if let target = note.pinnedTo, sorts[target] == nil {
      throw .noteTargetNotFound(
        note: note.id,
        target: target,
      )
    }
  }

  private func index<Item>(
    of identifier: ItemIdentifier,
    sort expected: ItemSort,
    in items: [Item],
    identifiedBy key: KeyPath<Item, ItemIdentifier>,
  ) throws(DiagramError) -> Int {
    guard try sort(of: identifier) == expected else {
      throw .wrongSortOfItem(identifier)
    }

    guard let index = items.firstIndex(where: { $0[keyPath: key] == identifier }) else {
      throw .itemNotFound(identifier)
    }

    return index
  }
}
