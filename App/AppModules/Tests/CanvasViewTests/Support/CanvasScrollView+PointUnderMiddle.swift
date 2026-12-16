import AppKit
@testable import CanvasView

extension CanvasScrollView {
  /// The point of the drawing under the middle of the room the window's bars leave, worked
  /// out here apart from the canvas's own sum.
  var pointUnderMiddle: CGPoint {
    let shown = contentView.bounds
    let insets = contentInsets
    let roomWidth = bounds.width - insets.left - insets.right
    let roomHeight = bounds.height - insets.top - insets.bottom
    return CGPoint(
      x: shown.minX + (insets.left + roomWidth / 2) / magnification,
      y: shown.minY + (insets.top + roomHeight / 2) / magnification,
    )
  }
}
