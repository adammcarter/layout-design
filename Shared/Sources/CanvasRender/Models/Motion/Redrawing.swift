import CoreBehaviour
import CoreDiagram

/// When a change is too large to play in its beats, one whose difference lists more than
/// `CanvasMotion.mostInBeats` items as added, removed or changed, the whole drawing is redrawn:
/// it fades once from a picture of the scene before to one of the scene after, and no item has a
/// look of its own. This is how far along that fade is; it moves nothing when the two scenes are
/// drawn the same.
struct Redrawing: Sendable {
  /// The one beat the fade plays on; empty when the scenes are drawn the same.
  let beat: MotionBeat

  /// The redraw of the change, or none when its difference lists no more than
  /// `CanvasMotion.mostInBeats` items, so it plays in its beats. With no scene before it fades
  /// from the bare canvas.
  init?(
    from before: DiagramScene?,
    to after: DiagramScene,
    difference: DiagramDifference,
  ) {
    guard Self.listed(in: difference) > CanvasMotion.mostInBeats else {
      return nil
    }

    beat = MotionBeat(
      from: 0,
      lasting: CanvasMotion.redrawingTime,
      easing: CanvasMotion.redrawingCurve,
      isEmpty: before == after,
    )
  }

  /// How many items the difference lists as added, removed or changed, of its shapes, notes,
  /// figures and connectors.
  static func listed(in difference: DiagramDifference) -> Int {
    count(difference.shapes) + count(difference.connectors) + count(difference.notes)
      + count(difference.figures)
  }

  private static func count(_ changes: ItemChanges<some Any>) -> Int {
    changes.added.count + changes.removed.count + changes.changed.count
  }
}
