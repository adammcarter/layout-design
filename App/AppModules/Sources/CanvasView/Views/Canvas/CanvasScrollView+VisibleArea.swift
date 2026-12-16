import AppKit
import CanvasRender
import CoreGeometry

extension CanvasScrollView {
  /// The part of the scene in the room the window's bars leave, in the scene's units.
  var visibleArea: Rect {
    let shown = contentView.bounds
    let insets = contentInsets
    let corner = CanvasArea.scenePoint(
      at: CGPoint(
        x: shown.minX + insets.left / magnification,
        y: shown.minY + insets.top / magnification,
      ),
      in: scene,
    )
    return Rect(
      x: corner.x,
      y: corner.y,
      width: (bounds.width - insets.left - insets.right) / magnification,
      height: (bounds.height - insets.top - insets.bottom) / magnification,
    )
  }

  /// The part of the scene in view clear of the strip the floating bars cover, in the scene's
  /// units: where a reveal shows what it shows, and what counts as in view for a change.
  var clearArea: Rect {
    var clear = visibleArea
    clear.size.height = clearRoom.height / magnification
    return clear
  }
}
