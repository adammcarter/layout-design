import AppKit

/// Lets the system's text layout break a line only after a space, a tab or a line break, as
/// the engine's own word wrap does, so a word joined by a hyphen or a slash is kept whole on
/// its line until it is wider than the line, and then cut where the line ends.
final class WordBreaks: NSObject, NSLayoutManagerDelegate {
  func layoutManager(
    _ layoutManager: NSLayoutManager,
    shouldBreakLineByWordBeforeCharacterAt index: Int,
  ) -> Bool {
    guard let storage = layoutManager.textStorage, index > 0 else {
      return true
    }

    let before = (storage.string as NSString).character(at: index - 1)
    return [" ", "\t", "\n"].contains { $0.utf16.first == before }
  }
}
