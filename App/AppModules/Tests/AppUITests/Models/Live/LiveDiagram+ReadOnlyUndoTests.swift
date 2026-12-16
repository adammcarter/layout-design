import CoreBehaviour
import CoreDiagram
import DiagramFiles
import Testing
@testable import AppUI

/// A window that may not change its document refuses Undo and Redo, with their menu items off,
/// whatever its history and undo manager hold.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramReadOnlyUndoTests {
  @Test
  func `undo after a reload changes nothing in a window that may not change its document`(
  ) async throws {
    var window = try await CountingWindow.open(commits: 1)
    try await window.reload()
    let live = window.stage.live
    let shown = live.diagram
    let reloaded = try DiagramDocument(data: DiagramFile.encode(shown))
    live.load(reloaded, undoManager: window.stage.undoManager, isEditable: false)

    live.undo()
    live.redo()
    await window.settle()

    #expect(live.diagram == shown)
    #expect(reloaded.diagram == shown)
    #expect(live.history.undoNames == [.move, .outsideChange])
    #expect(!window.stage.undoManager.canUndo)
    #expect(window.document.updates.isEmpty)
    await window.stage.end()
  }

  @Test(arguments: [true, false])
  func `a window that may not change its document refuses undo and redo, menu items off`(
    undoneFirst: Bool,
  ) async throws {
    let window = try await CountingWindow.open(commits: 2)
    let live = window.stage.live
    if undoneFirst {
      live.undo()
    }
    await window.settle()
    let shown = live.diagram
    let history = live.history
    let document = try #require(live.document)
    live.load(document, undoManager: window.stage.undoManager, isEditable: false)
    let updates = window.document.updates

    live.undo()
    live.redo()
    await window.settle()

    #expect(!live.canPerform(.undo))
    #expect(!live.canPerform(.redo))
    #expect(!live.canUndo)
    #expect(!live.canRedo)
    #expect(live.diagram == shown)
    #expect(document.diagram == shown)
    #expect(live.history == history)
    #expect(window.document.updates == updates)
    await window.stage.end()
  }
}
