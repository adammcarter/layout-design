import AppKit

extension CanvasScrollView {
  /// Has the window send the pointer's moves to the canvas while an arrow is armed, with an area
  /// of its own over what the canvas shows, and takes that area away once it is not.
  func followPointerWhileArmed() {
    let isArmed = onCancelLink != nil
    if isArmed, armedTracking == nil {
      let area = NSTrackingArea(
        rect: .zero,
        options: [.mouseMoved, .activeInKeyWindow, .inVisibleRect],
        owner: self,
        userInfo: nil,
      )
      addTrackingArea(area)
      armedTracking = area
    } else if !isArmed, let area = armedTracking {
      removeTrackingArea(area)
      armedTracking = nil
    }
  }

  /// Whether the event is Escape with no modifier held.
  static func isEscapeKey(_ event: NSEvent) -> Bool {
    let held = event.modifierFlags.intersection([.command, .control, .option, .shift])
    return held.isEmpty && event.keyCode == 53
  }
}
