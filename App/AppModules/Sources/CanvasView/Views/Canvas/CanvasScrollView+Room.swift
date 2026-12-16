import AppKit
import CoreBehaviour

extension CanvasScrollView {
  /// The scene the drawing shows; a new one is shown as `show(_:change:)` shows it.
  var scene: DiagramScene {
    get {
      drawing.scene
    }
    set {
      show(newValue, change: nil)
    }
  }

  /// The room the drawing has: the view less what the window's bars cover.
  var room: CGSize {
    CGSize(
      width: bounds.width - contentInsets.left - contentInsets.right,
      height: bounds.height - contentInsets.top - contentInsets.bottom,
    )
  }

  /// The point of the drawing under the middle of the room.
  var middleOfRoom: CGPoint {
    let shown = contentView.bounds
    return CGPoint(
      x: shown.minX + (contentInsets.left + room.width / 2) / magnification,
      y: shown.minY + (contentInsets.top + room.height / 2) / magnification,
    )
  }
}
