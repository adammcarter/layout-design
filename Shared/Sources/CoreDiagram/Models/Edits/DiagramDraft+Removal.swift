extension DiagramDraft {
  /// Removes the item and what cannot stand without it: a shape takes its connectors and
  /// the notes pinned to any of them, a connector takes its notes, and a note or a figure goes
  /// alone.
  /// The shapes inside a removed shape move up to its own container, in their order.
  mutating func remove(_ identifier: ItemIdentifier) throws(DiagramError) {
    switch try sort(of: identifier) {
    case .shape:
      try removeShape(identifier)
    case .connector:
      removeConnectors { $0.id == identifier }
    case .note:
      removeNotes { $0.id == identifier }
    case .figure:
      try figures.remove(at: figureIndex(identifier))
      sorts[identifier] = nil
    }
  }

  private mutating func removeShape(_ identifier: ItemIdentifier) throws(DiagramError) {
    let removed = try shapes.remove(at: shapeIndex(identifier))
    sorts[identifier] = nil

    for index in shapes.indices where shapes[index].container == identifier {
      shapes[index].container = removed.container
    }

    removeConnectors { $0.from == identifier || $0.to == identifier }
    removeNotes { $0.pinnedTo == identifier }
  }

  private mutating func removeConnectors(where isRemoved: (DiagramConnector) -> Bool) {
    var removed = Set<ItemIdentifier>()
    for connector in connectors where isRemoved(connector) {
      removed.insert(connector.id)
      sorts[connector.id] = nil
    }

    guard !removed.isEmpty else {
      return
    }

    connectors.removeAll { connector in
      removed.contains(connector.id)
    }
    removeNotes { note in
      guard let target = note.pinnedTo else {
        return false
      }

      return removed.contains(target)
    }
  }

  private mutating func removeNotes(where isRemoved: (DiagramNote) -> Bool) {
    for note in notes where isRemoved(note) {
      sorts[note.id] = nil
    }

    notes.removeAll(where: isRemoved)
  }
}
