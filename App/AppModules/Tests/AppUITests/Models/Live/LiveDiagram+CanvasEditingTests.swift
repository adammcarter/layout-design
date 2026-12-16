import AppKit
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Foundation
import Testing
@testable import AppUI
@testable import CanvasView

@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramCanvasEditingTests {
  /// What the window's diagram answers the canvas for every command.
  private struct Answers: Equatable {
    var choosable: Set<CanvasCommand>
    var undoWords: String?
    var redoWords: String?

    init(
      _ choosable: Set<CanvasCommand>,
      undo undoWords: String? = nil,
      redo redoWords: String? = nil,
    ) {
      self.choosable = choosable
      self.undoWords = undoWords
      self.redoWords = redoWords
    }

    @MainActor
    init(of live: LiveDiagram) {
      choosable = Set(CanvasCommand.allCases.filter { command in
        live.canPerform(command)
      })
      undoWords = live.words(for: .undo)
      redoWords = live.words(for: .redo)
    }
  }

  /// A click on the named box's middle, then a double-click there.
  private static func doubleClick(
    _ name: String,
    in live: LiveDiagram,
  ) throws {
    let middle = try DropStage.middle(of: name, in: live)
    live.pointer(.pressed(point: middle, slop: 3, extending: false))
    live.pointer(.released(point: middle))
    live.pointer(.doubleClicked(point: middle, slop: 3))
  }

  /// A canvas showing the window's scene and telling it everything, as the window's own does,
  /// focused, in a window that is never shown.
  private static func canvas(for live: LiveDiagram) throws -> (NSWindow, CanvasScrollView) {
    let canvas = CanvasScrollView(scene: live.scene)
    canvas.frame = CGRect(x: 0, y: 0, width: 800, height: 600)
    canvas.editing = live
    canvas.onPointer = { input in
      live.pointer(input)
    }
    canvas.onTextEdit = { outcome in
      live.textEdit(outcome)
    }
    let window = NSWindow(
      contentRect: canvas.frame,
      styleMask: [.titled],
      backing: .buffered,
      defer: true,
    )
    window.isReleasedWhenClosed = false
    window.contentView = canvas
    window.makeFirstResponder(canvas)
    try #require(window.firstResponder === canvas)
    return (window, canvas)
  }

  /// A left button event at a point of the canvas's drawing.
  private static func event(
    _ type: NSEvent.EventType,
    at point: CGPoint,
    on canvas: CanvasScrollView,
  ) throws -> NSEvent {
    try #require(
      NSEvent.mouseEvent(
        with: type,
        location: canvas.drawing.convert(point, to: nil),
        modifierFlags: [],
        timestamp: 0,
        windowNumber: canvas.window?.windowNumber ?? 0,
        context: nil,
        eventNumber: 0,
        clickCount: 1,
        pressure: 1,
      ),
    )
  }

  @Test
  func `with nothing to undo and nothing selected, only Select All can be chosen`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))

    #expect(Answers(of: stage.live) == Answers([.selectAll]))
    await stage.end()
  }

  @Test
  func `a diagram of only a figure can select it all`() async throws {
    let figure = try DiagramFigure(
      id: ItemIdentifier(validating: "f"),
      title: "",
      notation: FigureNotation(validating: "mermaid"),
      source: "graph TD; a --> b",
      position: DiagramPosition(point: Point(x: 0, y: 0), isPlacedByPerson: true),
      size: Size(width: 200, height: 120),
    )
    let stage = try await DropStage.open(
      Diagram(
        title: "Figure",
        direction: .down,
        shapes: [],
        connectors: [],
        notes: [],
        figures: [figure],
      ),
    )

    #expect(Answers(of: stage.live) == Answers([.selectAll]))
    stage.live.perform(.selectAll)
    #expect(stage.live.session.selection == [figure.id])
    await stage.end()
  }

  @Test
  func `an empty diagram has nothing to select`() async throws {
    let stage = try await DropStage.open(Diagram(title: "Empty", direction: .down))

    #expect(Answers(of: stage.live) == Answers([]))
    await stage.end()
  }

  @Test
  func `a move to undo is Undo Move, and a selection can be deleted`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try LiveDiagramUndoTests.drop("b", by: Point(x: 0, y: 60), in: live)

    #expect(live.history.undoName == .move)
    #expect(live.canDelete)
    #expect(
      Answers(of: live) == Answers([.undo, .delete, .selectAll, .cut, .copy], undo: "Move"),
    )
    await stage.end()
  }

  @Test
  func `a typing taken back is Redo Typing`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try Self.doubleClick("a", in: live)
    live.textEdit(.ended(text: "Orders"))
    LiveDiagramUndoTests.undo(live)

    #expect(live.history.redoName == .typing)
    #expect(Answers(of: live).redoWords == "Typing")
    #expect(Answers(of: live).choosable.isSuperset(of: [.redo, .selectAll]))
    #expect(!live.canPerform(.undo))
    await stage.end()
  }

  @Test
  func `a selection can be deleted, but not while the pointer holds it`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try LiveDiagramUndoTests.drop("b", by: Point(x: 0, y: 60), in: live)
    try LiveDiagramDeleteTests.select(["a"], in: live)
    #expect(
      Answers(of: live) == Answers([.undo, .delete, .selectAll, .cut, .copy], undo: "Move"),
    )

    _ = try DropStage.drag("a", by: Point(x: 30, y: 0), in: live)

    #expect(!live.canDelete)
    #expect(Answers(of: live) == Answers([.undo, .selectAll], undo: "Move"))
    await stage.end()
  }

  @Test
  func `each command carries out the diagram's own`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let before = try stage.saved()

    live.perform(.selectAll)
    #expect(live.session.selection.map(\.rawValue).sorted() == ["a", "a--b", "b", "c"])
    live.perform(.delete)
    #expect(live.diagram.shapes.isEmpty)
    live.perform(.undo)
    #expect(try stage.saved() == before)
    live.perform(.redo)
    #expect(live.diagram.shapes.isEmpty)
    #expect(live.history.undoName == .delete)
    await stage.end()
  }

  @Test
  func `after a drop the canvas's Undo item says Undo Move, with nothing built again`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let (_, canvas) = try Self.canvas(for: live)
    let undo = NSMenuItem(
      title: "Undo",
      action: NSSelectorFromString("undo:"),
      keyEquivalent: "z",
    )
    #expect(!canvas.validateMenuItem(undo))
    #expect(undo.title == "Undo")

    try LiveDiagramUndoTests.drop("b", by: Point(x: 0, y: 60), in: live)

    #expect(canvas.validateMenuItem(undo))
    #expect(undo.title == "Undo Move")
    await stage.end()
  }

  @Test
  func `after an edit ends, the menu's Undo reaches the diagram and takes the whole edit back`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let before = try stage.saved()
    let (window, canvas) = try Self.canvas(for: live)
    try Self.doubleClick("a", in: live)
    canvas.scene = live.scene
    let control = try #require(window.firstResponder as? NSTextView)
    control.insertText("Orders", replacementRange: control.selectedRange())
    canvas.scene = live.scene

    let away = CGPoint(x: 5, y: 5)
    try canvas.mouseDown(with: Self.event(.leftMouseDown, at: away, on: canvas))
    try canvas.mouseUp(with: Self.event(.leftMouseUp, at: away, on: canvas))
    canvas.scene = live.scene
    try #require(live.history.undoName == .typing)
    #expect(window.firstResponder === canvas)
    let undo = NSMenuItem(
      title: "Undo",
      action: NSSelectorFromString("undo:"),
      keyEquivalent: "z",
    )
    #expect(canvas.validateMenuItem(undo))
    #expect(undo.title == "Undo Typing")

    let undone = window.firstResponder?.tryToPerform(NSSelectorFromString("undo:"), with: undo)

    #expect(undone == true)
    #expect(try stage.saved() == before)
    #expect(live.history.redoName == .typing)
    await stage.end()
  }
}
