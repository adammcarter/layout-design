import AppKit
import CanvasRender
import CoreBehaviour
import Testing
@testable import CanvasView

/// A canvas over `TextStage.diagram()` that asks a recording diagram, beside a plain text
/// field standing in for the title bar's rename field, both in a view that keeps every key
/// passed on to it, in a window that is never shown and says it is the key window.
@MainActor
final class FocusStage {
  let window: KeyStageWindow
  let container: KeyRecordingView
  let canvas: CanvasScrollView
  let field: NSTextField
  let editing = RecordingCanvasEditing()

  init() throws {
    canvas = try CanvasScrollView.laidOut(
      scene: DiagramScene(diagram: TextStage.diagram(), measurer: CoreTextMeasurer()),
    )
    canvas.editing = editing
    field = NSTextField(string: "Diagram")
    field.frame = CGRect(x: 10, y: 610, width: 200, height: 22)
    container = KeyRecordingView(frame: CGRect(x: 0, y: 0, width: 800, height: 640))
    container.addSubview(canvas)
    container.addSubview(field)
    window = KeyStageWindow(
      contentRect: container.frame,
      styleMask: [.titled],
      backing: .buffered,
      defer: true,
    )
    window.isReleasedWhenClosed = false
    window.contentView = container
  }

  /// The field's text control, once the field has the focus.
  func focusField() throws -> NSTextView {
    try #require(window.makeFirstResponder(field))
    return try #require(field.currentEditor() as? NSTextView)
  }

  /// A key going down, as the system builds it.
  func event(_ key: Key) throws -> NSEvent {
    try #require(
      NSEvent.keyEvent(
        with: .keyDown,
        location: .zero,
        modifierFlags: key.modifiers,
        timestamp: 0,
        windowNumber: window.windowNumber,
        context: nil,
        characters: key.characters,
        charactersIgnoringModifiers: key.characters,
        isARepeat: false,
        keyCode: key.code,
      ),
    )
  }

  /// A key as the system sends it: its characters, its key code and the modifiers it carries,
  /// those the person holds and those the system adds, such as function for the arrows.
  struct Key: CustomTestStringConvertible, Sendable {
    let name: String
    let characters: String
    let code: UInt16
    let modifiers: NSEvent.ModifierFlags

    var testDescription: String {
      name
    }

    static let backwardDelete = Key(name: "delete", characters: "\u{7F}", code: 51, modifiers: [])
    static let forwardDelete = Key(
      name: "forward delete",
      characters: "\u{F728}",
      code: 117,
      modifiers: [.function],
    )

    /// Keys the canvas does not own.
    static let others: [Key] = [
      Key(name: "a", characters: "a", code: 0, modifiers: []),
      Key(
        name: "left arrow",
        characters: "\u{F702}",
        code: 123,
        modifiers: [.numericPad, .function],
      ),
      Key(
        name: "down arrow",
        characters: "\u{F701}",
        code: 125,
        modifiers: [.numericPad, .function],
      ),
      Key(name: "space", characters: " ", code: 49, modifiers: []),
      Key(name: "tab", characters: "\t", code: 48, modifiers: []),
      Key(name: "return", characters: "\r", code: 36, modifiers: []),
      Key(name: "escape", characters: "\u{1B}", code: 53, modifiers: []),
      Key(name: "command-delete", characters: "\u{7F}", code: 51, modifiers: [.command]),
      Key(name: "option-delete", characters: "\u{7F}", code: 51, modifiers: [.option]),
      Key(name: "shift-delete", characters: "\u{7F}", code: 51, modifiers: [.shift]),
      Key(name: "control-delete", characters: "\u{7F}", code: 51, modifiers: [.control]),
      Key(
        name: "command-forward delete",
        characters: "\u{F728}",
        code: 117,
        modifiers: [.function, .command],
      ),
      Key(name: "command-k", characters: "k", code: 40, modifiers: [.command]),
    ]
  }
}
