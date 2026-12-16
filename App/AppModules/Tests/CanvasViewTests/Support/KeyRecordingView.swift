import AppKit

/// A plain view that keeps every key that reaches it, as the next responder after the canvas.
final class KeyRecordingView: NSView {
  /// Every key that reached the view, in order.
  private(set) var keys: [NSEvent] = []

  override func keyDown(with event: NSEvent) {
    keys.append(event)
  }
}
