import CoreBehaviour
import CoreDiagram
import CoreGeometry
import DiagramFiles
import Foundation
import Testing
@testable import AppUI

/// The window's diagram loads its system document: another document with its own undo manager,
/// or another undo manager, starts afresh; the same document again changes only whether it may
/// be changed. A new document object with the same undo manager is a reload
/// (`LiveDiagramReloadingTests`).
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramLoadingTests {
  private typealias Undo = LiveDiagramUndoTests

  private static func delete(
    _ names: [String],
    in live: LiveDiagram,
  ) throws {
    try LiveDiagramDocumentTests.delete(names, in: live)
  }

  @Test
  func `another document with its own undo manager is shown afresh: nothing to undo, its own`(
  ) async throws {
    let inFile = try DropStage.diagram(placed: true)
    let stage = try await DropStage.open(inFile)
    let live = stage.live
    let first = try #require(live.document)
    try Self.delete(["c"], in: live)
    Undo.undo(live)
    try #require(stage.undoManager.canRedo)
    try ArrangeStage.select(["a", "b"], in: live)
    let withoutB = try inFile.applying([.remove(DropStage.identifier("b"))])
    let second = try DiagramDocument(data: DiagramFile.encode(withoutB))
    let manager = StepUndoManager()

    live.load(second, undoManager: manager, isEditable: true)

    #expect(live.document === second)
    #expect(live.diagram == withoutB)
    #expect(live.history == CanvasHistory())
    #expect(!stage.undoManager.canUndo)
    #expect(!stage.undoManager.canRedo)
    #expect(!manager.canUndo)
    #expect(manager.named.isEmpty)
    #expect(try live.session.selection == [DropStage.identifier("a")])

    live.delete()

    #expect(second.diagram.shapes.map(\.id.rawValue) == ["c"])
    #expect(first.diagram == inFile)
    #expect(manager.undoActionName == "Delete")
    await stage.end()
  }

  @Test
  func `the same document again keeps the history and the undo manager's steps`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try Self.delete(["c"], in: live)
    let document = try #require(live.document)

    live.load(document, undoManager: stage.undoManager, isEditable: true)

    #expect(live.history.undoName == .delete)
    #expect(stage.undoManager.canUndo)
    Undo.undo(live)
    #expect(try live.diagram == DropStage.diagram(placed: true))
    await stage.end()
  }

  @Test
  func `an undo manager that arrives after the document is taken, and commits land`() throws {
    let inFile = try DropStage.diagram(placed: true)
    let document = DiagramDocument(diagram: inFile)
    let live = LiveDiagram(diagram: inFile, measurer: MockTextMeasurer())
    let manager = StepUndoManager()
    live.load(document, undoManager: nil, isEditable: true)

    live.load(document, undoManager: manager, isEditable: true)
    try Self.delete(["c"], in: live)

    #expect(document.diagram.shapes.map(\.id.rawValue) == ["a", "b"])
    #expect(manager.canUndo)
  }

  @Test(arguments: [false, true])
  func `leave to change the same document is taken as it changes`(isEditable: Bool) throws {
    let inFile = try DropStage.diagram(placed: true)
    let document = DiagramDocument(diagram: inFile)
    let live = LiveDiagram(diagram: inFile, measurer: MockTextMeasurer())
    let manager = StepUndoManager()
    live.load(document, undoManager: manager, isEditable: !isEditable)

    live.load(document, undoManager: manager, isEditable: isEditable)
    try Self.delete(["c"], in: live)

    #expect(document.diagram.shapes.count == (isEditable ? 2 : 3))
    #expect(manager.canUndo == isEditable)
  }
}
