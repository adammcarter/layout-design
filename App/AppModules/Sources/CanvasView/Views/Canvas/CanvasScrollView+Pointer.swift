import AppKit
import CanvasRender
import CoreBehaviour
import CoreGeometry

extension CanvasScrollView {
  /// How far, in points on screen, a click may wander and still be a click.
  static let clickSlop: CGFloat = 3

  /// Told every change of a text being edited in place, and once how each edit ended.
  var onTextEdit: ((TextEditOutcome) -> Void)? {
    get {
      textEditing.onTextEdit
    }
    set {
      textEditing.onTextEdit = newValue
    }
  }

  /// The left button went down: the canvas takes the keyboard focus, which ends a text being
  /// edited in place, then a press at the scene point under it, with Shift extending the
  /// selection. The second click of a double-click is a double-click at the point instead, also
  /// once the canvas has the focus, and a third click is nothing. A drag never scrolls or pans
  /// the canvas.
  override func mouseDown(with event: NSEvent) {
    guard event.clickCount < 2 else {
      if event.clickCount == 2 {
        window?.makeFirstResponder(self)
        onPointer?(
          .doubleClicked(point: scenePoint(of: event), slop: Self.clickSlop / magnification),
        )
      }
      return
    }

    window?.makeFirstResponder(self)
    pressBegan()
    onPointer?(
      .pressed(
        point: scenePoint(of: event),
        slop: Self.clickSlop / magnification,
        extending: event.modifierFlags.contains(.shift),
      ),
    )
  }

  /// The pointer moved with no button held: while an arrow is armed from outside the canvas, a
  /// move to the scene point under it; at any other time nothing, as the system's view does.
  override func mouseMoved(with event: NSEvent) {
    guard onCancelLink != nil else {
      super.mouseMoved(with: event)
      return
    }

    onPointer?(.moved(to: scenePoint(of: event)))
  }

  override func mouseDragged(with event: NSEvent) {
    onPointer?(.moved(to: scenePoint(of: event)))
  }

  override func mouseUp(with event: NSEvent) {
    onPointer?(.released(point: scenePoint(of: event)))
    pressEnded()
  }

  /// The scene point under the event, wherever it falls in the room.
  private func scenePoint(of event: NSEvent) -> Point {
    CanvasArea.scenePoint(
      at: drawing.convert(event.locationInWindow, from: nil),
      in: scene,
    )
  }
}
