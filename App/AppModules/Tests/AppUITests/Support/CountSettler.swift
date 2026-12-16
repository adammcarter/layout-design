import AppKit

/// Waits until the system has counted every undo step closed or taken so far. A system document
/// counts the first step closed on its undo manager on a later turn of the main queue, after
/// every count asked for before it, and later steps at once (measured). So each wait closes one
/// step on a new document of its own and waits until that is counted: by then every earlier
/// count has been made, and a check that nothing was counted cannot pass only because the count
/// had not come yet.
@MainActor
final class CountSettler {
  /// Closes one step on a new document and waits until the system has counted it.
  func settle() async {
    let manager = UndoManager()
    manager.groupsByEvent = false
    let marker = ChangeCountingDocument(undoManager: manager)
    await withCheckedContinuation { continuation in
      marker.onUpdate = { [weak marker] in
        marker?.onUpdate = nil
        continuation.resume()
      }
      manager.beginUndoGrouping()
      manager.registerUndo(withTarget: marker) { _ in
        // Nothing to take back: only the count is wanted.
      }
      manager.endUndoGrouping()
    }
  }
}
