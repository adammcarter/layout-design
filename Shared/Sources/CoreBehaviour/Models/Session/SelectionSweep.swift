import CoreDiagram
import CoreGeometry

/// A drag that began with a press on empty canvas: the selection box it draws from the press
/// to the pointer, and what stays selected whatever the box takes.
struct SelectionSweep: Equatable, Sendable {
  /// Where the press began, in the scene's units.
  let start: Point

  /// How far the pointer may wander before the box shows.
  let slop: Double

  /// What stays selected whatever the box takes: the selection before the press when it was
  /// extending, or nothing.
  var kept: Set<ItemIdentifier>

  /// The box from the press to the pointer, once the pointer has gone further than the slop;
  /// from then on it stays, even if the pointer comes back.
  private(set) var box: Rect?

  /// The pointer is now at the point.
  mutating func move(to point: Point) {
    let across = point.x - start.x
    let down = point.y - start.y
    guard box != nil || across * across + down * down > slop * slop else {
      return
    }

    box = Rect(
      x: min(start.x, point.x),
      y: min(start.y, point.y),
      width: abs(across),
      height: abs(down),
    )
  }
}
