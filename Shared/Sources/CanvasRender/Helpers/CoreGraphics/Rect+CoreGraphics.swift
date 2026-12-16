import CoreGeometry
import CoreGraphics

package extension Rect {
  /// The same rectangle as Core Graphics spells it.
  var cgRect: CGRect {
    CGRect(
      x: origin.x,
      y: origin.y,
      width: size.width,
      height: size.height,
    )
  }
}
