/// What the canvas asks of the window's diagram to answer the Edit menu: whether a command can
/// be chosen, the words naming the step Undo and Redo would take, and the command itself. The
/// system asks the canvas each time the menu opens or a key equivalent is pressed, so the
/// answers are always those of the moment.
@MainActor
public protocol CanvasEditing: AnyObject {
  /// Whether the command can be chosen now.
  func canPerform(_ command: CanvasCommand) -> Bool

  /// The words naming the step Undo or Redo would take, such as "Move"; none when there is no
  /// step to take, or for any other command.
  func words(for command: CanvasCommand) -> String?

  /// Carries out the command.
  func perform(_ command: CanvasCommand)
}
