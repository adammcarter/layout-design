import AppKit
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import DiagramFiles
import Foundation
import Testing
@testable import AppUI
@testable import CanvasView

/// Tidy Up through the window: one call and one step, the saved places it leaves, the selection
/// afterwards, when it is dimmed, and the canvas held where it is.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramTidyUpTests {
  @Test
  func `with nothing selected one call saves no place for anything, one step undone as bytes`(
  ) async throws {
    let stage = try await DropStage.open(ArrangeStage.grouped())
    let live = stage.live
    try ArrangeStage.select([], in: live)
    let before = try stage.saved()
    try #require(ArrangeItem.tidyUp.isEnabled(in: live))

    LiveDiagramArrangeTests.choose(.tidyUp, in: live)

    #expect(stage.undoManager.steps == 1)
    let after = try stage.saved()
    let inFile = try DiagramFile.decode(after)
    #expect(inFile.shapes.allSatisfy { $0.position == nil })
    #expect(inFile.notes.allSatisfy { $0.position == nil })
    #expect(live.session.selection.isEmpty)
    #expect(live.words(for: .undo) == "Tidy Up")
    LiveDiagramUndoTests.undo(live)
    #expect(try stage.saved() == before)
    #expect(live.words(for: .redo) == "Tidy Up")
    LiveDiagramUndoTests.redo(live)
    #expect(try stage.saved() == after)
    await stage.end()
  }

  @Test
  func `a tidied selection is still selected, after one call and one step`() async throws {
    let stage = try await DropStage.open(ArrangeStage.grouped())
    let live = stage.live
    try ArrangeStage.select(["a", "b"], in: live)
    let selection = live.session.selection

    let saved = try await stage.edits {
      LiveDiagramArrangeTests.choose(.tidyUp, in: live)
    }

    #expect(saved.count == 1)
    #expect(live.session.selection == selection)
    #expect(live.words(for: .undo) == "Tidy Up")
    await stage.end()
  }

  @Test
  func `with nothing selected and nothing placed Tidy Up is dimmed and does nothing`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: false))
    let live = stage.live

    let saved = try await stage.edits {
      #expect(!ArrangeItem.tidyUp.isEnabled(in: live))
      live.tidyUp()
    }

    #expect(saved.isEmpty)
    #expect(!live.canUndo)
    await stage.end()
  }

  @Test
  func `in a window as it opened, a tidied selection moves no other box on screen`(
  ) async throws {
    let stage = try await DropStage.open(ArrangeStage.grouped())
    let live = stage.live
    try ArrangeStage.select(["b", "c"], in: live)
    let attached = try AttachedZoom(for: live)
    let canvas = attached.canvas
    let boundsBefore = live.baseScene.bounds
    let before = try ArrangeStage.shown("a", on: canvas)

    ArrangeItem.tidyUp.perform(in: live, zoom: attached.zoom)
    canvas.scene = live.baseScene

    try #require(stage.undoManager.steps == 1)
    #expect(live.baseScene.bounds != boundsBefore)
    let now = try ArrangeStage.shown("a", on: canvas)
    #expect(
      abs(now.x - before.x) < 0.5 && abs(now.y - before.y) < 0.5,
      "a went from \(before) to \(now)",
    )
    await stage.end()
  }
}
