import AppKit
import CanvasRender
import CoreBehaviour
import Testing
@testable import CanvasView

/// The text control has the keyboard focus while a text is edited, and with it the Edit menu
/// and the keys; the canvas has the focus back when the edit ends.
@MainActor
struct CanvasTextEditingFocusTests {
  /// How an edit ends.
  enum Ending: CaseIterable, CustomTestStringConvertible {
    case returnKey
    case escapeKey
    case clickElsewhere

    var testDescription: String {
      switch self {
      case .returnKey: "Return"
      case .escapeKey: "Escape"
      case .clickElsewhere: "a click elsewhere on the canvas"
      }
    }
  }

  /// A stage whose canvas asks a recording diagram that would take every command.
  private static func stage(isKey: Bool = true) throws -> (TextStage, RecordingCanvasEditing) {
    let stage = try TextStage(isKey: isKey)
    let editing = RecordingCanvasEditing()
    editing.choosable = Set(CanvasCommand.allCases)
    editing.undoWords = "Move"
    stage.canvas.editing = editing
    return (stage, editing)
  }

  /// Ends the edit as the person does.
  private static func end(
    _ ending: Ending,
    on stage: TextStage,
  ) throws {
    switch ending {
    case .returnKey:
      try stage.command(#selector(NSResponder.insertNewline(_:)))
      try stage.answer()
    case .escapeKey:
      try stage.command(#selector(NSResponder.cancelOperation(_:)))
    case .clickElsewhere:
      try stage.canvas.mouseDown(with: stage.event(.leftMouseDown, atDrawing: CGPoint(x: 5, y: 5)))
      try stage.answer()
    }
  }

  @Test
  func `starting an edit moves the focus from the canvas to the text control`() throws {
    let (stage, _) = try Self.stage()
    try #require(stage.window.firstResponder === stage.canvas)

    try stage.edit("a")

    #expect(try stage.window.firstResponder === stage.control())
  }

  @Test(arguments: Ending.allCases)
  func `ending an edit gives the focus back to the canvas`(ending: Ending) throws {
    let (stage, _) = try Self.stage()
    try stage.edit("a")
    try stage.type("Invoices")

    try Self.end(ending, on: stage)

    #expect(stage.controls.isEmpty)
    #expect(stage.window.firstResponder === stage.canvas)
  }

  @Test
  func `an edit ended by another view taking the focus leaves the focus with that view`() throws {
    let (stage, _) = try Self.stage()
    let field = NSTextField(string: "Diagram")
    stage.canvas.addSubviewBeside(field)
    try stage.edit("a")
    try stage.type("Invoices")

    try #require(stage.window.makeFirstResponder(field))
    try stage.answer()

    #expect(stage.reports == [.ended(text: "Invoices")])
    #expect(stage.controls.isEmpty)
    let editor = try #require(field.currentEditor())
    #expect(stage.window.firstResponder === editor)
  }

  @Test
  func `an edit ended while the window is not key does not give the canvas the focus`() throws {
    let (stage, _) = try Self.stage(isKey: true)
    try stage.edit("a")
    stage.resignKey()

    try stage.command(#selector(NSResponder.cancelOperation(_:)))

    #expect(stage.controls.isEmpty)
    #expect(stage.window.firstResponder !== stage.canvas)
  }

  @Test
  func `while a text is edited, Select All then Delete empty the control and reach no diagram`(
  ) throws {
    let (stage, editing) = try Self.stage()
    try stage.edit("a")
    let control = try stage.control()
    control.setSelectedRange(NSRange(location: 2, length: 0))

    let selected = stage.window.firstResponder?.tryToPerform(
      #selector(NSText.selectAll(_:)),
      with: nil,
    )
    let deleted = stage.window.firstResponder?.tryToPerform(#selector(NSText.delete(_:)), with: nil)

    #expect(selected == true)
    #expect(deleted == true)
    #expect(control.string.isEmpty)
    #expect(stage.window.firstResponder === control)
    #expect(editing.performed.isEmpty)
  }

  @Test
  func `while a text is edited, Undo takes back the typing in the control and reaches no diagram`(
  ) throws {
    let (stage, editing) = try Self.stage()
    try stage.edit("a")
    try stage.type("Invoices")
    let control = try stage.control()

    #expect(!stage.canvas.responds(to: NSSelectorFromString("undo:")))
    #expect(!stage.canvas.responds(to: NSSelectorFromString("redo:")))
    let undone = stage.window.firstResponder?.tryToPerform(NSSelectorFromString("undo:"), with: nil)
    let redone = stage.window.firstResponder?.tryToPerform(NSSelectorFromString("redo:"), with: nil)
    #expect(undone == true)
    #expect(redone == true)
    #expect(control.string == "Invoices")
    #expect(stage.window.firstResponder?
      .tryToPerform(NSSelectorFromString("undo:"), with: nil) == true)
    #expect(control.string == "Orders")
    #expect(editing.performed.isEmpty)
  }

  @Test
  func `while a text is edited, the delete keys are the control's`() throws {
    let (stage, editing) = try Self.stage()
    try stage.edit("a")
    let control = try stage.control()
    control.setSelectedRange(NSRange(location: 6, length: 0))
    let backspace = try #require(
      NSEvent.keyEvent(
        with: .keyDown,
        location: .zero,
        modifierFlags: [],
        timestamp: 0,
        windowNumber: stage.window.windowNumber,
        context: nil,
        characters: "\u{7F}",
        charactersIgnoringModifiers: "\u{7F}",
        isARepeat: false,
        keyCode: 51,
      ),
    )

    control.keyDown(with: backspace)

    #expect(control.string == "Order")
    #expect(editing.performed.isEmpty)
  }

  @Test
  func `once the edit has ended, the menu's actions reach the diagram again`() throws {
    let (stage, editing) = try Self.stage()
    try stage.edit("a")
    try stage.type("Invoices")
    try Self.end(.returnKey, on: stage)

    let undone = stage.window.firstResponder?.tryToPerform(NSSelectorFromString("undo:"), with: nil)

    #expect(undone == true)
    #expect(editing.performed == [.undo])
  }
}

private extension CanvasScrollView {
  /// Puts the canvas and the view side by side in a plain view, the window's content, so the
  /// view is not in the canvas's chain of responders, nor the canvas in the view's.
  func addSubviewBeside(_ view: NSView) {
    guard let window else {
      return
    }

    let container = NSView(frame: frame)
    removeFromSuperview()
    container.addSubview(self)
    view.frame = CGRect(x: 10, y: 10, width: 200, height: 22)
    container.addSubview(view)
    window.contentView = container
  }
}
