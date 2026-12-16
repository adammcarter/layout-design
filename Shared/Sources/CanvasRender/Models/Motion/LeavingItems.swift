import CoreBehaviour
import CoreDiagram

/// The items a change removed that leave, as the scene before drew them: its arrows, which pull
/// back, the notes pinned to those arrows, which leave with them, and its other shapes, notes and
/// figures. None when there is no scene before; an item the scene before does not draw does not
/// leave.
struct LeavingItems: Sendable {
  /// The connectors that pull back.
  let arrows: Set<ItemIdentifier>

  /// The notes pinned to a connector that pulls back, which leave on its beat.
  let withArrows: Set<ItemIdentifier>

  /// The shapes, notes and figures that leave after the arrows.
  let items: Set<ItemIdentifier>

  init(
    from before: DiagramScene?,
    difference: DiagramDifference,
  ) {
    guard let before else {
      arrows = []
      withArrows = []
      items = []
      return
    }

    let arrows = Set(difference.connectors.removed.map(\.id))
      .intersection(before.connectors.map(\.id))
    let drawnNotes = Set(before.notes.map(\.id))
    let notes = difference.notes.removed.filter { note in
      drawnNotes.contains(note.id)
    }
    let withArrows = notes.filter { note in
      note.pinnedTo.map(arrows.contains) ?? false
    }
    .map(\.id)

    self.arrows = arrows
    self.withArrows = Set(withArrows)
    items = Set(difference.shapes.removed.map(\.id))
      .intersection(before.shapes.map(\.id))
      .union(Set(notes.map(\.id)).subtracting(withArrows))
      .union(Set(difference.figures.removed.map(\.id)).intersection(before.figures.map(\.id)))
  }
}
