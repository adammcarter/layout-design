import AppKit

/// A window that is never shown but says whether it is the key window as the test sets it, so a
/// text control in it draws its selection as it does in the window a person types in, or in
/// one behind it.
final class KeyStageWindow: NSWindow {
  /// Whether the window says it is the key window.
  var isKey = true

  override var isKeyWindow: Bool {
    isKey
  }
}
