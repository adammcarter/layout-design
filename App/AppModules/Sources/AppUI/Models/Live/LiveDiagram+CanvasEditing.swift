import CanvasView
import CoreBehaviour

/// The window's diagram answers its canvas's Edit menu: Undo and Redo as its history allows,
/// named for the step each would take; Delete, Cut and Copy when something is selected and
/// nothing is under way; Paste when the pasteboard holds diagram items and nothing is under way;
/// Select All when the diagram has anything in it.
extension LiveDiagram: CanvasEditing {
  func canPerform(_ command: CanvasCommand) -> Bool {
    switch command {
    case .undo:
      canUndo
    case .redo:
      canRedo
    case .delete:
      canDelete
    case .selectAll:
      !(diagram.shapes.isEmpty && diagram.connectors.isEmpty && diagram.notes.isEmpty
        && diagram.figures.isEmpty)
    case .cut, .copy:
      canCopy
    case .paste:
      canPaste
    }
  }

  func words(for command: CanvasCommand) -> String? {
    switch command {
    case .undo:
      history.undoName.map(Self.words)
    case .redo:
      history.redoName.map(Self.words)
    case .delete, .selectAll, .cut, .copy, .paste:
      nil
    }
  }

  func perform(_ command: CanvasCommand) {
    switch command {
    case .undo:
      undo()
    case .redo:
      redo()
    case .delete:
      delete()
    case .selectAll:
      selectAll()
    case .cut:
      cut()
    case .copy:
      copy()
    case .paste:
      paste()
    }
  }

  /// What the Edit menu calls a step.
  nonisolated static func words(for name: CanvasHistory.StepName) -> String {
    switch name {
    case .move:
      "Move"
    case .resize:
      "Resize"
    case .connect:
      "Connect"
    case .typing:
      "Typing"
    case .delete:
      "Delete"
    case .paste:
      "Paste"
    case .cut:
      "Cut"
    case .insert:
      "Insert"
    case .outsideChange:
      "Outside Change"
    default:
      otherWords(for: name)
    }
  }
}
