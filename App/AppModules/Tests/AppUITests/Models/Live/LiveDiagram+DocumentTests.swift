import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Foundation
import Testing
@testable import AppUI

/// The window's diagram and its system document: every commit is held by the document and is
/// one step on the document's undo manager, which steps the window's history back and forth.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramDocumentTests {
  private typealias Undo = LiveDiagramUndoTests

  /// The document's snapshot, as the system takes it before writing.
  private static func snapshot(of stage: DropStage) throws -> Diagram {
    try #require(stage.live.document).snapshot(contentType: .layoutDesignDiagram)
  }

  /// Selects the named boxes and deletes them, as the Edit menu does.
  static func delete(
    _ names: [String],
    in live: LiveDiagram,
  ) throws {
    try ArrangeStage.select(names, in: live)
    live.delete()
  }

  @Test
  func `a commit changes the diagram before it returns and registers one undo named for it`(
  ) async throws {
    let inFile = try DropStage.diagram(placed: true)
    let stage = try await DropStage.open(inFile)
    let live = stage.live

    try Self.delete(["c"], in: live)

    let expected = try inFile.applying([.remove(DropStage.identifier("c"))])
    #expect(live.diagram == expected)
    #expect(try Self.snapshot(of: stage) == expected)
    #expect(stage.undoManager.steps == 1)
    #expect(stage.undoManager.canUndo)
    #expect(stage.undoManager.undoActionName == "Delete")
    #expect(!stage.undoManager.canRedo)
    await stage.end()
  }

  @Test
  func `a refused commit changes nothing, records nothing and registers nothing`() async throws {
    let inFile = try DropStage.diagram(placed: true)
    let stage = try await DropStage.open(inFile)
    let live = stage.live

    try live.commit([.remove(DropStage.identifier("missing"))], as: .delete)

    #expect(live.diagram == inFile)
    #expect(try Self.snapshot(of: stage) == inFile)
    #expect(live.history == CanvasHistory())
    #expect(!stage.undoManager.canUndo)
    #expect(stage.undoManager.steps == 0)
    await stage.end()
  }

  @Test
  func `an empty batch is no commit and registers nothing`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))

    stage.live.commit([], as: .align)

    #expect(!stage.undoManager.canUndo)
    #expect(stage.live.history == CanvasHistory())
    await stage.end()
  }

  @Test
  func `the undo manager's undo and redo step the diagram back and forth, one step each, twice`(
  ) async throws {
    let inFile = try DropStage.diagram(placed: true)
    let stage = try await DropStage.open(inFile)
    let live = stage.live
    try Self.delete(["c"], in: live)
    let deleted = live.diagram
    let manager = stage.undoManager

    for _ in 0 ..< 2 {
      manager.undo()
      #expect(live.diagram == inFile)
      #expect(try Self.snapshot(of: stage) == inFile)
      #expect(!manager.canUndo)
      #expect(manager.canRedo)
      #expect(manager.redoActionName == "Delete")
      #expect(live.history.redoName == .delete)
      #expect(live.history.undoName == nil)

      manager.redo()
      #expect(live.diagram == deleted)
      #expect(try Self.snapshot(of: stage) == deleted)
      #expect(manager.canUndo)
      #expect(!manager.canRedo)
      #expect(manager.undoActionName == "Delete")
      #expect(live.history.undoName == .delete)
      #expect(live.history.redoName == nil)
    }
    #expect(manager.steps == 1)
    await stage.end()
  }

  @Test
  func `a commit after an undo leaves nothing to redo, in the history or the undo manager`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try Self.delete(["c"], in: live)
    Undo.undo(live)
    try #require(stage.undoManager.canRedo)

    try Self.delete(["b"], in: live)

    #expect(!stage.undoManager.canRedo)
    #expect(!live.canRedo)
    #expect(stage.undoManager.undoActionName == "Delete")
    await stage.end()
  }

  @Test
  func `two commits in one test body are two steps under the stage's undo manager`(
  ) async throws {
    let inFile = try DropStage.diagram(placed: true)
    let stage = try await DropStage.open(inFile)
    let live = stage.live
    try Self.delete(["c"], in: live)
    let first = live.diagram
    try Self.delete(["b"], in: live)

    stage.undoManager.undo()
    #expect(live.diagram == first)
    stage.undoManager.undo()
    #expect(live.diagram == inFile)
    await stage.end()
  }

  @Test
  func `two commits in one test body are taken back together by a plain undo manager`() throws {
    let inFile = try DropStage.diagram(placed: true)
    let live = LiveDiagram(diagram: inFile, measurer: MockTextMeasurer())
    let manager = UndoManager()
    live.load(DiagramDocument(diagram: inFile), undoManager: manager, isEditable: true)
    try Self.delete(["c"], in: live)
    try Self.delete(["b"], in: live)

    let afterBoth = live.diagram

    manager.undo()
    #expect(live.diagram == inFile)
    #expect(!live.canUndo)
    manager.redo()
    #expect(live.diagram == afterBoth)
    #expect(!live.canRedo)
    manager.undo()
    #expect(live.diagram == inFile)
  }

  @Test
  func `the snapshot is the committed diagram, never a drag or a text being typed`(
  ) async throws {
    let inFile = try DropStage.diagram(placed: true)
    let stage = try await DropStage.open(inFile)
    let live = stage.live

    let end = try DropStage.drag("a", by: Point(x: 40, y: 30), in: live)
    try #require(DropStage.frames(in: live.scene)["a"]?.origin == Point(x: 40, y: 30))
    #expect(try Self.snapshot(of: stage) == inFile)
    live.pointer(.released(point: end))
    let dropped = live.diagram
    #expect(dropped != inFile)
    #expect(try Self.snapshot(of: stage) == dropped)

    let middle = try DropStage.middle(of: "b", in: live)
    live.pointer(.doubleClicked(point: middle, slop: 3))
    live.textEdit(.changed(text: "Typed so far"))
    #expect(try Self.snapshot(of: stage) == dropped)
    live.textEdit(.cancelled)

    Undo.undo(live)
    #expect(try Self.snapshot(of: stage) == inFile)
    Undo.redo(live)
    #expect(try Self.snapshot(of: stage) == dropped)
    await stage.end()
  }

  @Test
  func `a committed text is one step, named Typing`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let middle = try DropStage.middle(of: "a", in: live)

    live.pointer(.doubleClicked(point: middle, slop: 3))
    live.textEdit(.changed(text: "O"))
    live.textEdit(.changed(text: "Orders"))
    live.textEdit(.ended(text: "Orders"))

    #expect(stage.undoManager.steps == 1)
    #expect(stage.undoManager.undoActionName == "Typing")
    #expect(try stage.reread().shapes.first?.title == "Orders")
    await stage.end()
  }

  @Test
  func `a new untitled document can be edited, undone and redone`() {
    let document = DiagramDocument()
    let live = LiveDiagram(diagram: document.diagram, measurer: MockTextMeasurer())
    let manager = StepUndoManager()
    live.load(document, undoManager: manager, isEditable: true)

    live.insert(.service, visibleArea: LiveDiagramInsertTests.shown)

    #expect(document.diagram.shapes.map(\.id.rawValue) == ["service"])
    manager.undo()
    #expect(document.diagram.shapes.isEmpty)
    manager.redo()
    #expect(document.diagram.shapes.map(\.id.rawValue) == ["service"])
  }

  @Test(arguments: [false, true])
  func `with no undo manager, or no leave to change the document, nothing is committed`(
    hasUndoManager: Bool,
  ) throws {
    let inFile = try DropStage.diagram(placed: true)
    let document = DiagramDocument(diagram: inFile)
    let live = LiveDiagram(diagram: inFile, measurer: MockTextMeasurer())
    let manager = StepUndoManager()
    live.load(
      document,
      undoManager: hasUndoManager ? manager : nil,
      isEditable: !hasUndoManager,
    )

    try Self.delete(["c"], in: live)
    let end = try DropStage.drag("a", by: Point(x: 40, y: 30), in: live)
    live.pointer(.released(point: end))

    #expect(live.diagram == inFile)
    #expect(document.diagram == inFile)
    #expect(!live.canUndo)
    #expect(!manager.canUndo)
  }

  @Test
  func `undo is ignored during a drag, and the undo manager itself still steps the history`(
  ) async throws {
    let inFile = try DropStage.diagram(placed: true)
    let stage = try await DropStage.open(inFile)
    let live = stage.live
    try Self.delete(["c"], in: live)
    let deleted = live.diagram
    _ = try DropStage.drag("a", by: Point(x: 40, y: 30), in: live)
    try #require(live.isBusy)

    live.undo()
    #expect(live.diagram == deleted)
    #expect(stage.undoManager.canUndo)

    stage.undoManager.undo()
    #expect(live.diagram == inFile)
    #expect(live.history.redoName == .delete)
    await stage.end()
  }

  @Test
  func `the toolbar's Undo and Redo go through the undo manager`() async throws {
    let inFile = try DropStage.diagram(placed: true)
    let stage = try await DropStage.open(inFile)
    let live = stage.live
    try Self.delete(["c"], in: live)
    let deleted = live.diagram

    ToolbarAction.undo.perform(in: live, zoom: nil, addBox: AddBoxPopover())
    #expect(live.diagram == inFile)
    #expect(stage.undoManager.canRedo)
    #expect(!stage.undoManager.canUndo)

    ToolbarAction.redo.perform(in: live, zoom: nil, addBox: AddBoxPopover())
    #expect(live.diagram == deleted)
    #expect(stage.undoManager.canUndo)
    #expect(!stage.undoManager.canRedo)
    await stage.end()
  }

  @Test
  func `the undo manager keeps as many steps as the history`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let boxA = try DropStage.identifier("a")
    var firstMove: Diagram?
    for step in 1 ... 101 {
      live.commit(
        [.move(
          boxA,
          to: DiagramPosition(point: Point(x: Double(step), y: 0), isPlacedByPerson: true),
        )],
        as: .move,
      )
      if step == 1 {
        firstMove = live.diagram
      }
    }

    var undone = 0
    while stage.undoManager.canUndo {
      stage.undoManager.undo()
      undone += 1
    }

    #expect(undone == 100)
    #expect(!live.canUndo)
    #expect(live.diagram == firstMove)
    await stage.end()
  }
}
