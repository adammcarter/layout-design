/// What differs between two diagrams: the title, the direction, and each list's added,
/// removed, changed and reordered items.
///
/// It is a plain value made from the two diagrams; it says what differs, not how to tell
/// it. Ids are reported in the diagrams' own order, so the same two diagrams always give
/// the same value.
public struct DiagramDifference: Equatable, Sendable {
  /// The title, when it differs.
  public let titleChange: ValueChange<String>?

  /// The flow direction, when it differs.
  public let directionChange: ValueChange<FlowDirection>?

  /// How the shapes differ.
  public let shapes: ItemChanges<DiagramShape>

  /// How the connectors differ.
  public let connectors: ItemChanges<DiagramConnector>

  /// How the notes differ.
  public let notes: ItemChanges<DiagramNote>

  /// How the figures differ.
  public let figures: ItemChanges<DiagramFigure>

  /// Compares an earlier diagram with a later one.
  public init(
    from before: Diagram,
    to after: Diagram,
  ) {
    titleChange = before.title == after.title
      ? nil
      : ValueChange(before: before.title, after: after.title)
    directionChange = before.direction == after.direction
      ? nil
      : ValueChange(before: before.direction, after: after.direction)
    shapes = ItemChanges(
      before: before.shapes,
      after: after.shapes,
      identifier: \.id,
      parts: ChangedParts.init(from:to:),
    )
    connectors = ItemChanges(
      before: before.connectors,
      after: after.connectors,
      identifier: \.id,
      parts: ChangedParts.init(from:to:),
    )
    notes = ItemChanges(
      before: before.notes,
      after: after.notes,
      identifier: \.id,
      parts: ChangedParts.init(from:to:),
    )
    figures = ItemChanges(
      before: before.figures,
      after: after.figures,
      identifier: \.id,
      parts: ChangedParts.init(from:to:),
    )
  }

  /// Whether the two diagrams are the same, list order included.
  public var isEmpty: Bool {
    titleChange == nil
      && directionChange == nil
      && shapes.isEmpty
      && connectors.isEmpty
      && notes.isEmpty
      && figures.isEmpty
  }

  /// Whether anything differs that a person would notice: everything except positions
  /// changed by layout alone.
  public var isNoticeable: Bool {
    titleChange != nil
      || directionChange != nil
      || shapes.isNoticeable
      || connectors.isNoticeable
      || notes.isNoticeable
      || figures.isNoticeable
  }

  /// The removed connectors that started or ended at a removed shape, read from the earlier
  /// diagram, in its order; none when the shape was not removed.
  ///
  /// A connector between two removed shapes is given for each of them.
  public func connectorsRemoved(withShape shape: ItemIdentifier) -> [DiagramConnector] {
    guard shapes.removed.contains(where: { $0.id == shape }) else {
      return []
    }

    return connectors.removed.filter { connector in
      connector.from == shape || connector.to == shape
    }
  }

  /// The removed notes that were pinned to a removed shape or connector, read from the
  /// earlier diagram, in its order; for a shape, also those pinned to the connectors
  /// removed with it. None when the item was not removed.
  public func notesRemoved(with item: ItemIdentifier) -> [DiagramNote] {
    var targets: Set<ItemIdentifier> = []
    if shapes.removed.contains(where: { $0.id == item }) {
      targets.insert(item)
      targets.formUnion(connectorsRemoved(withShape: item).map(\.id))
    } else if connectors.removed.contains(where: { $0.id == item }) {
      targets.insert(item)
    }

    return notes.removed.filter { note in
      note.pinnedTo.map(targets.contains) ?? false
    }
  }
}
