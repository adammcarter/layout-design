/// A command of the Edit menu the canvas answers while it has the keyboard focus.
public enum CanvasCommand: CaseIterable, Sendable {
  /// Takes back the window's last step.
  case undo
  /// Brings back the step taken back last.
  case redo
  /// Deletes the selection, from the menu or either delete key.
  case delete
  /// Selects everything in the diagram.
  case selectAll
  /// Puts the selection on the pasteboard and deletes it.
  case cut
  /// Puts the selection on the pasteboard.
  case copy
  /// Adds what the pasteboard holds to the diagram.
  case paste
}
