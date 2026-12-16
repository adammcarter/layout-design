import CoreGeometry

/// One step of the person's pointer on the canvas, in the scene's units.
public enum PointerInput: Equatable, Sendable {
  /// The button went down at the point. `slop` is how far the pointer may wander before
  /// letting go and still count as a click; `extending` is whether the press adds to the
  /// selection or takes from it, as it does with Shift held.
  case pressed(point: Point, slop: Double, extending: Bool)

  /// The pointer moved with the button down.
  case moved(to: Point)

  /// The button came up at the point.
  case released(point: Point)

  /// The button went down a second time in quick succession at the point, after the first
  /// click's own press and release. `slop` is the same distance a press is given, which
  /// sets how near a connector's line the point must be to land on it.
  case doubleClicked(point: Point, slop: Double)
}
