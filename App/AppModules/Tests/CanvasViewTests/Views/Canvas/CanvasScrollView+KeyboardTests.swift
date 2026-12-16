import AppKit
import CanvasRender
import CoreBehaviour
import Testing
@testable import CanvasView

@MainActor
struct CanvasScrollViewKeyboardTests {
  /// Where a click lands on the canvas.
  enum Place: CaseIterable, CustomTestStringConvertible {
    case box
    case emptyCanvas
    case pastDrawing

    var testDescription: String {
      switch self {
      case .box: "on a box"
      case .emptyCanvas: "on empty canvas"
      case .pastDrawing: "on the room past the drawing"
      }
    }
  }

  /// The Edit menu's actions the canvas answers, with the command each carries out.
  enum Action: CaseIterable, CustomTestStringConvertible {
    case undo
    case redo
    case delete
    case selectAll
    case cut
    case copy
    case paste

    /// Cut, Copy and Paste.
    static let clipboard: [Action] = [.cut, .copy, .paste]

    var selector: Selector {
      switch self {
      case .undo: NSSelectorFromString("undo:")
      case .redo: NSSelectorFromString("redo:")
      case .delete: #selector(NSText.delete(_:))
      case .selectAll: #selector(NSText.selectAll(_:))
      case .cut: #selector(NSText.cut(_:))
      case .copy: #selector(NSText.copy(_:))
      case .paste: #selector(NSText.paste(_:))
      }
    }

    var command: CanvasCommand {
      switch self {
      case .undo: .undo
      case .redo: .redo
      case .delete: .delete
      case .selectAll: .selectAll
      case .cut: .cut
      case .copy: .copy
      case .paste: .paste
      }
    }

    /// The system's own item for the action, as the Edit menu has it.
    var systemItem: NSMenuItem {
      switch self {
      case .undo: NSMenuItem(title: "Undo", action: selector, keyEquivalent: "z")
      case .redo: NSMenuItem(title: "Redo", action: selector, keyEquivalent: "Z")
      case .delete: NSMenuItem(title: "Delete", action: selector, keyEquivalent: "")
      case .selectAll: NSMenuItem(title: "Select All", action: selector, keyEquivalent: "a")
      case .cut: NSMenuItem(title: "Cut", action: selector, keyEquivalent: "x")
      case .copy: NSMenuItem(title: "Copy", action: selector, keyEquivalent: "c")
      case .paste: NSMenuItem(title: "Paste", action: selector, keyEquivalent: "v")
      }
    }

    var testDescription: String {
      NSStringFromSelector(selector)
    }
  }

  /// A left button press at the place, sent to the view the window would send it to.
  private static func click(
    _ place: Place,
    on stage: FocusStage,
  ) throws {
    let canvas = stage.canvas
    let drawing = canvas.drawing
    let inWindow: CGPoint
    switch place {
    case .box:
      let shape = try #require(canvas.scene.shapes.first { $0.id.rawValue == "a" })
      let rect = CanvasArea.viewRect(of: shape.frame, in: canvas.scene)
      inWindow = drawing.convert(CGPoint(x: rect.midX, y: rect.midY), to: nil)
    case .emptyCanvas:
      inWindow = drawing.convert(CGPoint(x: 5, y: 5), to: nil)
    case .pastDrawing:
      inWindow = canvas.convert(CGPoint(x: 3, y: 3), to: nil)
    }
    let event = try #require(
      NSEvent.mouseEvent(
        with: .leftMouseDown,
        location: inWindow,
        modifierFlags: [],
        timestamp: 0,
        windowNumber: stage.window.windowNumber,
        context: nil,
        eventNumber: 0,
        clickCount: 1,
        pressure: 1,
      ),
    )
    let container = try #require(canvas.superview)
    let target = try #require(container.hitTest(container.convert(inWindow, from: nil)))
    #expect(target === (place == .pastDrawing ? canvas.contentView : drawing))
    target.mouseDown(with: event)
  }

  // MARK: Focus

  @Test
  func `the canvas takes the keyboard focus and draws no focus ring`() throws {
    let stage = try FocusStage()

    #expect(stage.canvas.acceptsFirstResponder)
    #expect(stage.canvas.focusRingType == .none)
  }

  @Test
  func `the canvas has the focus once its window shows it`() throws {
    let stage = try FocusStage()

    #expect(stage.window.firstResponder === stage.canvas)
  }

  @Test
  func `a canvas put in a window where another view has the focus leaves it there`() throws {
    let stage = try FocusStage()
    let editor = try stage.focusField()
    stage.canvas.removeFromSuperview()

    stage.container.addSubview(stage.canvas)

    #expect(stage.window.firstResponder === editor)
  }

  @Test(arguments: Place.allCases)
  func `a click on the canvas gives it the focus`(place: Place) throws {
    let stage = try FocusStage()
    _ = try stage.focusField()

    try Self.click(place, on: stage)

    #expect(stage.window.firstResponder === stage.canvas)
  }

  // MARK: Actions

  @Test(arguments: Action.allCases)
  func `with the canvas focused, the menu's action reaches the diagram once`(
    action: Action,
  ) throws {
    let stage = try FocusStage()
    stage.editing.choosable = Set(CanvasCommand.allCases)
    try #require(stage.window.firstResponder === stage.canvas)

    let sent = stage.window.firstResponder?.tryToPerform(action.selector, with: action.systemItem)

    #expect(sent == true)
    #expect(stage.editing.performed == [action.command])
  }

  @Test(arguments: [FocusStage.Key.backwardDelete, .forwardDelete])
  func `either delete key deletes the selection once, and goes no further`(
    key: FocusStage.Key,
  ) throws {
    let stage = try FocusStage()
    stage.editing.choosable = [.delete]

    try stage.canvas.keyDown(with: stage.event(key))

    #expect(stage.editing.performed == [.delete])
    #expect(stage.container.keys.isEmpty)
  }

  @Test(arguments: [FocusStage.Key.backwardDelete, .forwardDelete])
  func `a delete key with nothing to delete, or while busy, is passed on to the next responder`(
    key: FocusStage.Key,
  ) throws {
    let stage = try FocusStage()
    stage.editing.choosable = Set(CanvasCommand.allCases).subtracting([.delete])
    let event = try stage.event(key)

    stage.canvas.keyDown(with: event)

    #expect(stage.editing.performed.isEmpty)
    #expect(stage.container.keys == [event])
  }

  @Test(arguments: FocusStage.Key.others)
  func `any other key is passed on to the next responder untouched`(key: FocusStage.Key) throws {
    let stage = try FocusStage()
    stage.editing.choosable = Set(CanvasCommand.allCases)
    let event = try stage.event(key)

    stage.canvas.keyDown(with: event)

    #expect(stage.editing.performed.isEmpty)
    #expect(stage.container.keys == [event])
  }

  /// The first responder in the chain from the window's focus that answers the action, as the
  /// system finds the target of an item with none of its own.
  private static func target(
    of action: Selector,
    in window: NSWindow,
  ) -> NSResponder? {
    var responder = window.firstResponder
    while let current = responder, !current.responds(to: action) {
      responder = current.nextResponder
    }
    return responder
  }

  @Test(arguments: Action.clipboard)
  func `while a text is edited in place, cut, copy and paste are the text control's`(
    action: Action,
  ) throws {
    let stage = try TextStage()
    let editing = RecordingCanvasEditing()
    editing.choosable = Set(CanvasCommand.allCases)
    stage.canvas.editing = editing
    try stage.edit("a")
    let control = try stage.control()
    try #require(stage.window.firstResponder === control)

    #expect(!stage.canvas.responds(to: action.selector))
    #expect(Self.target(of: action.selector, in: stage.window) === control)
    #expect(editing.performed.isEmpty)
  }

  @Test(arguments: Action.clipboard)
  func `with another field focused, cut, copy and paste are that field's`(action: Action) throws {
    let stage = try FocusStage()
    stage.editing.choosable = Set(CanvasCommand.allCases)
    let editor = try stage.focusField()

    #expect(!stage.canvas.responds(to: action.selector))
    #expect(Self.target(of: action.selector, in: stage.window) === editor)
    #expect(stage.editing.performed.isEmpty)
  }

  // MARK: Validation

  @Test
  func `the Undo and Redo items are enabled as the diagram allows and named for its step`() throws {
    let stage = try FocusStage()
    stage.editing.choosable = [.undo, .redo]
    stage.editing.undoWords = "Move"
    stage.editing.redoWords = "Typing"
    let undo = Action.undo.systemItem
    let redo = Action.redo.systemItem

    #expect(stage.canvas.validateMenuItem(undo))
    #expect(stage.canvas.validateMenuItem(redo))
    #expect(undo.title == "Undo Move")
    #expect(redo.title == "Redo Typing")
  }

  @Test
  func `the Undo and Redo items with nothing to take are dimmed and plain`() throws {
    let stage = try FocusStage()
    stage.editing.undoWords = "Move"
    stage.editing.redoWords = "Typing"
    let undo = Action.undo.systemItem
    let redo = Action.redo.systemItem
    undo.title = "Undo Resize"
    redo.title = "Redo Resize"

    #expect(!stage.canvas.validateMenuItem(undo))
    #expect(!stage.canvas.validateMenuItem(redo))
    #expect(undo.title == "Undo")
    #expect(redo.title == "Redo")
  }

  @Test(arguments: [Action.delete, .selectAll], [true, false])
  func `the Delete and Select All items are enabled only when the diagram allows`(
    action: Action,
    isAllowed: Bool,
  ) throws {
    let stage = try FocusStage()
    stage.editing.choosable = isAllowed ? [action.command] : []
    let item = action.systemItem
    let title = item.title

    #expect(stage.canvas.validateMenuItem(item) == isAllowed)
    #expect(item.title == title)
  }

  @Test(arguments: Action.clipboard, [true, false])
  func `the Cut, Copy and Paste items are enabled only when the diagram allows`(
    action: Action,
    isAllowed: Bool,
  ) throws {
    let stage = try FocusStage()
    stage.editing.choosable = isAllowed ? [action.command] : []
    let item = action.systemItem
    let title = item.title

    #expect(stage.canvas.validateMenuItem(item) == isAllowed)
    #expect(item.title == title)
  }

  @Test
  func `an item that is not the canvas's is left as it is`() throws {
    let stage = try FocusStage()
    let item = NSMenuItem(
      title: "Zoom In",
      action: NSSelectorFromString("zoomIn:"),
      keyEquivalent: "+",
    )

    #expect(stage.canvas.validateMenuItem(item))
    #expect(item.title == "Zoom In")
  }

  @Test
  func `the titles follow the diagram at the moment of asking`() throws {
    let stage = try FocusStage()
    let undo = Action.undo.systemItem
    #expect(!stage.canvas.validateMenuItem(undo))
    #expect(undo.title == "Undo")

    stage.editing.choosable = [.undo]
    stage.editing.undoWords = "Move"
    #expect(stage.canvas.validateMenuItem(undo))
    #expect(undo.title == "Undo Move")

    stage.editing.undoWords = "Connect"
    #expect(stage.canvas.validateMenuItem(undo))
    #expect(undo.title == "Undo Connect")
  }

  // MARK: Other fields

  @Test
  func `with another field focused, its keys and the menu's actions are its own`() throws {
    let stage = try FocusStage()
    stage.editing.choosable = Set(CanvasCommand.allCases)
    let editor = try stage.focusField()
    editor.allowsUndo = true
    editor.setSelectedRange(NSRange(location: 7, length: 0))

    try editor.keyDown(with: stage.event(.backwardDelete))
    #expect(editor.string == "Diagra")
    #expect(!stage.canvas.responds(to: NSSelectorFromString("undo:")))
    #expect(editor.tryToPerform(NSSelectorFromString("undo:"), with: nil))
    #expect(editor.string == "Diagram")
    #expect(editor.tryToPerform(#selector(NSText.selectAll(_:)), with: nil))
    #expect(editor.tryToPerform(#selector(NSText.delete(_:)), with: nil))
    #expect(editor.string.isEmpty)
    #expect(stage.window.firstResponder === editor)
    #expect(stage.editing.performed.isEmpty)
    #expect(stage.container.keys.isEmpty)
  }
}
