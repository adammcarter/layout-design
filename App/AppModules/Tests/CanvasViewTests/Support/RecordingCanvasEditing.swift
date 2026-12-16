@testable import CanvasView

/// A window's diagram as the canvas sees it, with what can be chosen and the words of Undo
/// and Redo set by the test, and every command the canvas carried out kept in order.
@MainActor
final class RecordingCanvasEditing: CanvasEditing {
  /// The commands that can be chosen.
  var choosable: Set<CanvasCommand> = []

  /// The words naming the step Undo would take.
  var undoWords: String?

  /// The words naming the step Redo would take.
  var redoWords: String?

  /// Every command carried out, in order.
  private(set) var performed: [CanvasCommand] = []

  func canPerform(_ command: CanvasCommand) -> Bool {
    choosable.contains(command)
  }

  func words(for command: CanvasCommand) -> String? {
    switch command {
    case .undo: undoWords
    case .redo: redoWords
    case .delete, .selectAll, .cut, .copy, .paste: nil
    }
  }

  func perform(_ command: CanvasCommand) {
    performed.append(command)
  }
}
