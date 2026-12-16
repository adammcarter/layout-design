import CanvasRender
import CoreDiagram

/// One change to the window's diagram from outside it, as an agent's write, another app's
/// save, Revert or Restore brings: the difference it made, the shapes, notes and figures it
/// added, which the canvas brings into view when none is in view, and every item that arrives
/// with them: the arrows that end on an added shape and the notes pinned to an added shape or
/// such an arrow. Each change has a number of its own, so the same change made again is a new
/// one. Each item may carry the agent known to have made its change, which the ring round it
/// shows; an item with none rings in grey.
public struct OutsideChange: Equatable, Sendable {
  /// This change's own number.
  public let number: Int

  /// What the change made differ.
  public let difference: DiagramDifference

  /// The shapes, notes and figures the change added, to bring into view.
  public let items: Set<ItemIdentifier>

  /// The items that arrive: the added ones and what came with them.
  public let arriving: Set<ItemIdentifier>

  /// What a canvas that follows changes shows: the shapes, notes and figures the change added or
  /// altered, and the two ends of each arrow it added or altered. A change of where layout alone
  /// put an item counts for nothing, nor does a removal.
  let followed: Set<ItemIdentifier>

  /// The diagram before the change and after it.
  let before: Diagram
  let after: Diagram

  /// The agent known to have made the change of each item, by the item's id.
  public private(set) var owners: [ItemIdentifier: ChangeOwner] = [:]

  /// The shapes, notes and figures the change added, altered or removed.
  public var touched: Set<ItemIdentifier> {
    let shapes = difference.shapes.added + difference.shapes.removed
      + difference.shapes.changed.map(\.after)
    let notes = difference.notes.added + difference.notes.removed
      + difference.notes.changed.map(\.after)
    let figures = difference.figures.added + difference.figures.removed
      + difference.figures.changed.map(\.after)
    return Set(shapes.map(\.id) + notes.map(\.id) + figures.map(\.id))
  }

  /// The change, under its number, that made the diagram after from the one before.
  public init(
    number: Int,
    from before: Diagram,
    to after: Diagram,
  ) {
    let difference = DiagramDifference(from: before, to: after)
    let shapes = Set(difference.shapes.added.map(\.id))
    let items = shapes.union(difference.notes.added.map(\.id))
      .union(difference.figures.added.map(\.id))
    let arrows = Set(
      after.connectors.filter { connector in
        shapes.contains(connector.from) || shapes.contains(connector.to)
      }
      .map(\.id),
    )
    let pinned = after.notes.filter { note in
      guard let target = note.pinnedTo else {
        return false
      }

      return shapes.contains(target) || arrows.contains(target)
    }

    self.number = number
    self.difference = difference
    self.items = items
    arriving = items.union(arrows).union(pinned.map(\.id))
    followed = Self.followed(in: difference)
    self.before = before
    self.after = after
  }

  /// The shapes, notes and figures the difference added or altered other than by layout alone,
  /// and the ends of each arrow it added or altered so.
  private static func followed(in difference: DiagramDifference) -> Set<ItemIdentifier> {
    let shapes = difference.shapes.added + altered(difference.shapes)
    let notes = difference.notes.added + altered(difference.notes)
    let figures = difference.figures.added + altered(difference.figures)
    let arrows = difference.connectors.added + altered(difference.connectors)
    let ends = arrows.flatMap { arrow in
      [arrow.from, arrow.to]
    }
    return Set(shapes.map(\.id) + notes.map(\.id) + figures.map(\.id) + ends)
  }

  /// The items of one list, as they are after, that changed other than by layout alone.
  private static func altered<Item>(_ changes: ItemChanges<Item>) -> [Item] {
    changes.changed.filter { change in
      !change.parts.subtracting(.laidOut).isEmpty
    }
    .map(\.after)
  }

  /// This change and a newer one as one change, under the newer one's number: from the diagram
  /// before this one to the diagram after the newer one, so what this one added and the newer
  /// one took away is gone, and what either added and the other kept arrives.
  /// Each item keeps the owner of its newest change.
  func folding(_ newer: OutsideChange) -> OutsideChange {
    OutsideChange(number: newer.number, from: before, to: newer.after)
      .owned(by: owners.merging(newer.owners) { _, newest in
        newest
      })
  }

  /// This change with the agent known to have made the change of each item, by its id.
  public func owned(by owners: [ItemIdentifier: ChangeOwner]) -> OutsideChange {
    var owned = self
    owned.owners = owners
    return owned
  }
}
