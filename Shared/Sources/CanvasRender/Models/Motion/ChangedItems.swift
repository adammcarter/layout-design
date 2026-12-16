import CoreBehaviour
import CoreDiagram

/// The items a change altered, which cross-fade, and those whose content it changed, which ring.
/// An item is altered when both scenes draw it as the same kind of item but differently, read
/// from what is drawn, so a group whose frame grew and an arrow whose route moved count though
/// their own diagram entries are the same; selection and where a new label would go are not
/// drawn and count for nothing. A card whose source or title changed counts though its card is
/// drawn the same, for its picture changes. An item that arrives is not altered too. An item
/// rings when the difference lists its text or style as changed (a card's source or title), and
/// both scenes draw it as a shape, a note or a card. None of either with no scene before.
struct ChangedItems: Sendable {
  /// The items that cross-fade from how the scene before drew them.
  let altered: Set<ItemIdentifier>

  /// The shapes, notes and figures whose content changed, which ring.
  let ringed: Set<ItemIdentifier>

  init(
    from before: DiagramScene?,
    to after: DiagramScene,
    difference: DiagramDifference,
    arriving: Set<ItemIdentifier>,
  ) {
    guard let before else {
      altered = []
      ringed = []
      return
    }

    let shapes = Set(before.shapes.map(\.id)).intersection(after.shapes.map(\.id))
    let notes = Set(before.notes.map(\.id)).intersection(after.notes.map(\.id))
    let figures = Set(before.figures.map(\.id)).intersection(after.figures.map(\.id))
    let retexted = Set(Self.content(of: difference.figures, id: \.id)).intersection(figures)
    let altered = Self.differing(before.shapes, after.shapes, id: \.id, drawn: Self.drawn)
      .union(Self.differing(before.connectors, after.connectors, id: \.id, drawn: Self.drawn))
      .union(Self.differing(before.notes, after.notes, id: \.id, drawn: Self.drawn))
      .union(Self.differing(before.figures, after.figures, id: \.id, drawn: Self.drawn))
      .union(retexted)
      .subtracting(arriving)
    self.altered = altered
    ringed = Set(Self.content(of: difference.shapes, id: \.id)).intersection(shapes)
      .union(Set(Self.content(of: difference.notes, id: \.id)).intersection(notes))
      .union(retexted)
      .subtracting(arriving)
  }

  /// The items of one list whose text or style the difference lists as changed.
  private static func content<Item>(
    of changes: ItemChanges<Item>,
    id: (Item) -> ItemIdentifier,
  ) -> [ItemIdentifier] {
    changes.changed.filter { change in
      !change.parts.isDisjoint(with: [.text, .style])
    }
    .map { change in
      id(change.after)
    }
  }

  /// The items of the list after that the list before has under the same identifier, drawn
  /// differently.
  private static func differing<Item: Equatable>(
    _ before: [Item],
    _ after: [Item],
    id: (Item) -> ItemIdentifier,
    drawn: (Item) -> Item,
  ) -> Set<ItemIdentifier> {
    var earlier: [ItemIdentifier: Item] = [:]
    for item in before {
      earlier[id(item)] = drawn(item)
    }
    return Set(after.filter { item in
      earlier[id(item)].map { old in
        old != drawn(item)
      } ?? false
    }
    .map(id))
  }

  private static func drawn(_ shape: SceneShape) -> SceneShape {
    var shape = shape
    shape.isSelected = false
    shape.isResizable = true
    return shape
  }

  private static func drawn(_ connector: SceneConnector) -> SceneConnector {
    var connector = connector
    connector.isSelected = false
    connector.labelPoint = .zero
    return connector
  }

  private static func drawn(_ note: SceneNote) -> SceneNote {
    var note = note
    note.isSelected = false
    return note
  }

  private static func drawn(_ figure: SceneFigure) -> SceneFigure {
    var figure = figure
    figure.isSelected = false
    return figure
  }
}
