/// How one list of a diagram, its shapes, connectors, notes or figures, differs between two
/// diagrams.
///
/// Items are matched by id within the list. Every list is read once and looked up through
/// a table by id, so the time grows with the number of items, not with its square.
public struct ItemChanges<Item: Equatable & Sendable>: Equatable, Sendable {
  /// The items only the later diagram has, in its order.
  public let added: [Item]

  /// The items only the earlier diagram has, in its order.
  public let removed: [Item]

  /// The items both diagrams have that differ, in the later diagram's order.
  public let changed: [ItemChange<Item>]

  /// Whether the items both diagrams have stand in a different order.
  public let isReordered: Bool

  init(
    before: [Item],
    after: [Item],
    identifier: (Item) -> ItemIdentifier,
    parts: (Item, Item) -> ChangedParts,
  ) {
    var earlier = [ItemIdentifier: Item](minimumCapacity: before.count)
    for item in before {
      earlier[identifier(item)] = item
    }

    var added: [Item] = []
    var changed: [ItemChange<Item>] = []
    var kept: [ItemIdentifier] = []
    var later = Set<ItemIdentifier>(minimumCapacity: after.count)
    for item in after {
      let id = identifier(item)
      later.insert(id)
      guard let old = earlier[id] else {
        added.append(item)
        continue
      }

      kept.append(id)
      if old != item {
        changed.append(ItemChange(before: old, after: item, parts: parts(old, item)))
      }
    }

    self.added = added
    self.changed = changed
    removed = before.filter { item in
      !later.contains(identifier(item))
    }
    isReordered = !before.lazy.map(identifier).filter(later.contains).elementsEqual(kept)
  }

  /// Whether nothing in the list differs, its order included.
  public var isEmpty: Bool {
    added.isEmpty && removed.isEmpty && changed.isEmpty && !isReordered
  }

  /// Whether anything in the list differs apart from positions changed by layout.
  public var isNoticeable: Bool {
    guard added.isEmpty, removed.isEmpty, !isReordered else {
      return true
    }

    return changed.contains { change in
      !change.parts.subtracting(.laidOut).isEmpty
    }
  }
}
