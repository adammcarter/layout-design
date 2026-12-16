import CoreBehaviour
@testable import CanvasView

/// A window's diagram as the canvas sees it, where every command can be chosen and carrying one
/// out shows the scene the test set for it, as the store's answer would, with every command
/// kept in order.
@MainActor
final class SceneSwappingEditing: CanvasEditing {
  /// The canvas the scenes are shown on.
  weak var canvas: CanvasScrollView?

  /// The scene each command shows once carried out; a command with none shows nothing new.
  var scenes: [CanvasCommand: DiagramScene] = [:]

  /// Every command carried out, in order.
  private(set) var performed: [CanvasCommand] = []

  func canPerform(_: CanvasCommand) -> Bool {
    true
  }

  func words(for _: CanvasCommand) -> String? {
    nil
  }

  func perform(_ command: CanvasCommand) {
    performed.append(command)
    if let scene = scenes[command] {
      canvas?.scene = scene
    }
  }
}
