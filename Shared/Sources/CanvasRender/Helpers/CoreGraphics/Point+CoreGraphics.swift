import CoreGeometry
import CoreGraphics

extension Point {
  /// The point as Core Graphics takes it.
  var cgPoint: CGPoint {
    CGPoint(
      x: x,
      y: y,
    )
  }
}
