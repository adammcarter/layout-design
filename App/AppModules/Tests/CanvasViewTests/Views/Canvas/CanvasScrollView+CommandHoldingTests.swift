import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// A command of the Edit menu that changes the diagram changes the drawing's size: from that
/// moment the view is the person's, and everything that stays in the drawing stays at its
/// window point, whichever way the drawing grows or shrinks. Copy and Select All change
/// nothing, and leave the view as it was.
@MainActor
struct CanvasScrollViewCommandHoldingTests {
  /// How the canvas follows the drawing when the command comes, and at what zoom.
  enum Setup: CaseIterable, CustomTestStringConvertible {
    case opening
    case whole
    case wholeInSmallWindow
    case person
    case personZoomed

    var testDescription: String {
      switch self {
      case .opening: "as it opened"
      case .whole: "whole, after Zoom to Fit"
      case .wholeInSmallWindow: "whole, below actual size"
      case .person: "where the person left it"
      case .personZoomed: "where the person left it, at 150%"
      }
    }
  }

  /// A command and what it does to the drawing.
  enum Change: CaseIterable, CustomTestStringConvertible {
    case pasteGrowingRightAndDown
    case pasteGrowingLeftAndUp
    case deleteShrinkingLeft
    case deleteShrinkingTop
    case deleteShrinkingRight
    case deleteShrinkingBottom
    case cut
    case undo
    case redo
    case deleteKey
    case forwardDeleteKey

    var testDescription: String {
      switch self {
      case .pasteGrowingRightAndDown: "a paste growing it right and down"
      case .pasteGrowingLeftAndUp: "a paste growing it left and up"
      case .deleteShrinkingLeft: "a delete shrinking it from the left"
      case .deleteShrinkingTop: "a delete shrinking it from the top"
      case .deleteShrinkingRight: "a delete shrinking it from the right"
      case .deleteShrinkingBottom: "a delete shrinking it from the bottom"
      case .cut: "a cut shrinking it from the left"
      case .undo: "an undo growing it left and up"
      case .redo: "a redo shrinking it from the right"
      case .deleteKey: "the delete key shrinking it from the top"
      case .forwardDeleteKey: "the forward delete key shrinking it from the left"
      }
    }

    /// The command carried out.
    var command: CanvasCommand {
      switch self {
      case .pasteGrowingRightAndDown, .pasteGrowingLeftAndUp: .paste
      case .deleteShrinkingLeft, .deleteShrinkingTop, .deleteShrinkingRight,
           .deleteShrinkingBottom, .deleteKey, .forwardDeleteKey: .delete
      case .cut: .cut
      case .undo: .undo
      case .redo: .redo
      }
    }

    /// The boxes of the square the command takes away, and the box it adds with its place.
    var change: (removed: [String], added: [String: Point]) {
      switch self {
      case .pasteGrowingRightAndDown: ([], ["e": Point(x: 600, y: 450)])
      case .pasteGrowingLeftAndUp, .undo: ([], ["e": Point(x: -350, y: -280)])
      case .deleteShrinkingLeft, .cut, .forwardDeleteKey: (["a", "c"], [:])
      case .deleteShrinkingTop, .deleteKey: (["a", "b"], [:])
      case .deleteShrinkingRight, .redo: (["b", "d"], [:])
      case .deleteShrinkingBottom: (["c", "d"], [:])
      }
    }
  }

  /// The square of boxes, `a` at its top-left corner.
  static let square: [String: Point] = [
    "a": Point(x: 0, y: 0),
    "b": Point(x: 300, y: 0),
    "c": Point(x: 0, y: 200),
    "d": Point(x: 300, y: 200),
  ]

  /// A canvas, its window, and the diagram it asks.
  private struct Stage {
    let drag: DragStage
    let window: KeyStageWindow
    let editing: SceneSwappingEditing
  }

  /// A canvas over the square, with the keyboard focus, in a window of the size that is never
  /// shown, asking a diagram that shows the scene set for each command.
  private static func stage(
    in size: CGSize = CGSize(width: 800, height: 600),
  ) throws -> Stage {
    let stage = try DragStage(DragStage.boxes(square), in: size)
    stage.canvas.prefersLessMotion = {
      true
    }
    let editing = SceneSwappingEditing()
    editing.canvas = stage.canvas
    stage.canvas.editing = editing
    let window = KeyStageWindow(
      contentRect: CGRect(origin: .zero, size: size),
      styleMask: [.titled],
      backing: .buffered,
      defer: true,
    )
    window.isReleasedWhenClosed = false
    window.contentView = stage.canvas
    stage.canvas.layoutSubtreeIfNeeded()
    try #require(window.makeFirstResponder(stage.canvas))
    return Stage(drag: stage, window: window, editing: editing)
  }

  /// The scene of the square with the boxes taken away and added.
  private static func scene(
    without removed: [String],
    adding added: [String: Point],
  ) throws -> DiagramScene {
    var places = square
    for name in removed {
      places[name] = nil
    }
    places.merge(added) { _, new in
      new
    }
    return try DiagramScene(diagram: DragStage.boxes(places), measurer: CoreTextMeasurer())
  }

  /// Puts the canvas in the setup.
  private static func set(
    _ setup: Setup,
    on canvas: CanvasScrollView,
  ) {
    switch setup {
    case .opening:
      break
    case .whole, .wholeInSmallWindow:
      canvas.showWhole()
    case .person:
      NotificationCenter.default.post(
        name: NSScrollView.willStartLiveScrollNotification,
        object: canvas,
      )
    case .personZoomed:
      canvas.zoom(to: 1.5)
    }
  }

  /// How far apart two points are, the wider of across and down.
  private static func distance(
    _ point: CGPoint,
    _ other: CGPoint,
  ) -> CGFloat {
    max(abs(point.x - other.x), abs(point.y - other.y))
  }

  /// A key going down, as the system builds it.
  private static func key(
    _ characters: String,
    code: UInt16,
    modifiers: NSEvent.ModifierFlags,
    in window: NSWindow,
  ) throws -> NSEvent {
    try #require(
      NSEvent.keyEvent(
        with: .keyDown,
        location: .zero,
        modifierFlags: modifiers,
        timestamp: 0,
        windowNumber: window.windowNumber,
        context: nil,
        characters: characters,
        charactersIgnoringModifiers: characters,
        isARepeat: false,
        keyCode: code,
      ),
    )
  }

  /// The menu's action for the command, sent to the window's focus.
  private static func selector(for command: CanvasCommand) -> Selector {
    switch command {
    case .undo: NSSelectorFromString("undo:")
    case .redo: NSSelectorFromString("redo:")
    case .delete: #selector(NSText.delete(_:))
    case .selectAll: #selector(NSText.selectAll(_:))
    case .cut: #selector(NSText.cut(_:))
    case .copy: #selector(NSText.copy(_:))
    case .paste: #selector(NSText.paste(_:))
    }
  }

  @Test(arguments: Setup.allCases, Change.allCases)
  func `a command that changes the drawing leaves every box that stays at its window point`(
    setup: Setup,
    change: Change,
  ) throws {
    let size = setup == .wholeInSmallWindow
      ? CGSize(width: 300, height: 200)
      : CGSize(width: 800, height: 600)
    let staged = try Self.stage(in: size)
    let (stage, window, editing) = (staged.drag, staged.window, staged.editing)
    Self.set(setup, on: stage.canvas)
    if setup == .wholeInSmallWindow {
      try #require(stage.canvas.magnification < 1)
    }
    let before = try stage.shownShapes()
    let changed = change.change
    editing.scenes[change.command] = try Self.scene(without: changed.removed, adding: changed.added)
    let zoom = stage.canvas.magnification

    switch change {
    case .deleteKey:
      try stage.canvas.keyDown(with: Self.key("\u{7F}", code: 51, modifiers: [], in: window))
    case .forwardDeleteKey:
      try stage.canvas.keyDown(
        with: Self.key("\u{F728}", code: 117, modifiers: [.function], in: window),
      )
    default:
      let sent = window.firstResponder?.tryToPerform(Self.selector(for: change.command), with: nil)
      try #require(sent == true)
    }

    #expect(editing.performed == [change.command])
    #expect(stage.canvas.magnification == zoom)
    let after = try stage.shownShapes()
    for (name, point) in before where !changed.removed.contains(name) {
      let now = try #require(after[name])
      #expect(Self.distance(point, now) < 0.5, "\(name) went from \(point) to \(now)")
    }
  }

  @Test(arguments: [CanvasCommand.copy, .selectAll])
  func `copy and select all leave the canvas following the window as it opened`(
    command: CanvasCommand,
  ) throws {
    let staged = try Self.stage()
    let (stage, window, editing) = (staged.drag, staged.window, staged.editing)

    let sent = window.firstResponder?.tryToPerform(Self.selector(for: command), with: nil)
    try #require(sent == true)
    stage.canvas.resize(to: CGSize(width: 1000, height: 900))

    #expect(editing.performed == [command])
    #expect(stage.canvas.following == .opening)
    let miss = stage.canvas.miss(across: .middle, down: .middle)
    #expect(abs(miss.x) < 0.5 && abs(miss.y) < 0.5, "it is \(miss) from the middle")
  }

  @Test(arguments: [false, true])
  func `after a command, an outside change growing the drawing moves nothing, nor a pan between`(
    isPanned: Bool,
  ) throws {
    let staged = try Self.stage()
    let (stage, window, editing) = (staged.drag, staged.window, staged.editing)
    editing.scenes[.paste] = try Self.scene(without: [], adding: ["e": Point(x: 600, y: 450)])
    let sent = window.firstResponder?.tryToPerform(#selector(NSText.paste(_:)), with: nil)
    try #require(sent == true)
    if isPanned {
      var shown = stage.canvas.contentView.bounds
      shown.origin.x += 37
      shown.origin.y += 23
      stage.canvas.contentView.scroll(to: shown.origin)
      stage.canvas.reflectScrolledClipView(stage.canvas.contentView)
    }
    let before = try stage.shownShapes()

    stage.canvas.scene = try Self.scene(
      without: [],
      adding: ["e": Point(x: 600, y: 450), "f": Point(x: -400, y: -300)],
    )

    let after = try stage.shownShapes()
    for (name, point) in before {
      let now = try #require(after[name])
      #expect(Self.distance(point, now) < 0.5, "\(name) went from \(point) to \(now)")
    }
  }
}
