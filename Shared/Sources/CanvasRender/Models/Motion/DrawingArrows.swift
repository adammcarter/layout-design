import CoreBehaviour
import CoreDiagram

/// The arrows a change added that draw themselves, from their start to their end, and what waits
/// for their lines to be whole: their labels and badges, and the notes pinned to them. An arrow
/// draws when the scene after draws it and it arrives or the difference lists it as added. A note
/// waits when it arrives and the difference lists it, added or changed, as pinned to such an
/// arrow; every other arriving note grows in on the arrive beat.
struct DrawingArrows: Sendable {
  /// The connectors that draw themselves.
  let arrows: Set<ItemIdentifier>

  /// Whether any of them has a label or a badge to fade in once its line is whole.
  let hasLabels: Bool

  /// The notes pinned to them, which arrive once their lines are whole.
  let notes: Set<ItemIdentifier>

  init(
    to after: DiagramScene,
    difference: DiagramDifference,
    arriving: Set<ItemIdentifier>,
  ) {
    let added = Set(difference.connectors.added.map(\.id))
    let drawing = after.connectors.filter { connector in
      arriving.contains(connector.id) || added.contains(connector.id)
    }
    let arrows = Set(drawing.map(\.id))
    let listed = difference.notes.added + difference.notes.changed.map(\.after)
    let notes = listed.filter { note in
      arriving.contains(note.id) && (note.pinnedTo.map(arrows.contains) ?? false)
    }

    self.arrows = arrows
    hasLabels = drawing.contains { connector in
      connector.label != nil || connector.badge != nil
    }
    self.notes = Set(notes.map(\.id))
  }

  /// When the arrows draw themselves: from the start of the arrive beat, once it is
  /// `CanvasMotion.arrowDrawingStart` through its time, over `CanvasMotion.arrowDrawingTime`.
  func drawing(after arrive: MotionBeat) -> MotionBeat {
    MotionBeat(
      from: arrive.start + arrive.length * CanvasMotion.arrowDrawingStart,
      lasting: CanvasMotion.arrowDrawingTime,
      easing: CanvasMotion.arrowDrawingCurve,
      isEmpty: arrows.isEmpty,
    )
  }

  /// When their labels and badges fade in: once their lines are whole.
  func labelling(after draw: MotionBeat) -> MotionBeat {
    MotionBeat(
      from: draw.end,
      lasting: CanvasMotion.labelArrivingTime,
      easing: CanvasMotion.arrivingCurve,
      isEmpty: !hasLabels,
    )
  }

  /// When the notes pinned to them arrive: once their lines are whole, as other notes do.
  func pinning(after draw: MotionBeat) -> MotionBeat {
    MotionBeat(
      from: draw.end,
      lasting: CanvasMotion.arrivingTime,
      easing: CanvasMotion.arrivingCurve,
      isEmpty: notes.isEmpty,
    )
  }
}
