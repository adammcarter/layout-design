import AppKit

/// A window that reports the pixels per point it is given, whatever screen it would be on, so
/// a test can draw a canvas as a 1x or a 2x screen shows it.
final class ScaledWindow: NSWindow {
  /// The pixels per point the window reports; the screen's when none is given.
  var scale: CGFloat?

  override var backingScaleFactor: CGFloat {
    scale ?? super.backingScaleFactor
  }
}
