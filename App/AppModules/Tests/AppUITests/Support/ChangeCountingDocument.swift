import AppKit

/// A system document that autosaves in place, as the app's do, over an undo manager of the
/// test's own. It keeps each change-count update the system's undo counting gives it, by name,
/// and never saves.
@MainActor
final class ChangeCountingDocument: NSDocument {
  /// Each change-count update, in order: done, undone, redone, cleared, or the raw value.
  private(set) var updates: [String] = []

  /// Told each change-count update as it is made.
  var onUpdate: (() -> Void)?

  init(undoManager: UndoManager) {
    super.init()
    self.undoManager = undoManager
  }

  override nonisolated static var autosavesInPlace: Bool {
    true
  }

  /// The file was read again, as the system leaves it after a reload: nothing unsaved, and no
  /// update kept.
  func reverted() {
    updateChangeCount(.changeCleared)
    updates = []
  }

  override func updateChangeCount(_ change: NSDocument.ChangeType) {
    super.updateChangeCount(change)
    updates.append(Self.word(for: change))
    onUpdate?()
  }

  override func scheduleAutosaving() {
    // Never saves: only the count is under test.
  }

  private static func word(for change: NSDocument.ChangeType) -> String {
    switch change {
    case .changeDone:
      "done"
    case .changeUndone:
      "undone"
    case .changeRedone:
      "redone"
    case .changeCleared:
      "cleared"
    default:
      "\(change.rawValue)"
    }
  }
}
