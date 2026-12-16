import AppKit
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Foundation
import Testing
@testable import AppUI
@testable import CanvasView

/// Each item of the Arrange menu, chosen in a window, saves one step named for it that undo and
/// redo take back and forth as bytes, and holds the canvas where it is.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct ArrangeItemPerformingTests {
  @Test(arguments: ArrangeItem.all)
  func `an item saves one call, one step with its own words, undone and redone as bytes`(
    item: ArrangeItem,
  ) async throws {
    let stage = try await DropStage.open(ArrangeStage.grouped())
    let live = stage.live
    try ArrangeStage.select(ArrangeStage.selection(for: item), in: live)
    let attached = try AttachedZoom(for: live)
    let before = try stage.saved()
    try #require(item.isEnabled(in: live))

    item.perform(in: live, zoom: attached.zoom)

    #expect(stage.undoManager.steps == 1)
    #expect(attached.canvas.following == .person)
    let after = try stage.saved()
    #expect(after != before)
    #expect(live.words(for: .undo) == LiveDiagram.words(for: item.stepName))
    if item == .group {
      live.textEdit(.cancelled)
    }
    LiveDiagramUndoTests.undo(live)
    #expect(try stage.saved() == before)
    #expect(live.words(for: .redo) == LiveDiagram.words(for: item.stepName))
    LiveDiagramUndoTests.redo(live)
    #expect(try stage.saved() == after)
    await stage.end()
  }

  @Test(
    arguments: [
      (ArrangeItem.align(.right), ["a", "c"], ["b", "c"]),
      (.group, ["c"], ["a", "b", "c"]),
      (.ungroup, ["g"], ["a", "b", "c"]),
    ],
  )
  func `in a window as it opened, a command that changes the drawing's bounds moves no other box`(
    item: ArrangeItem,
    selected: [String],
    unmoved: [String],
  ) async throws {
    let stage = try await DropStage.open(ArrangeStage.grouped())
    let live = stage.live
    try ArrangeStage.select(selected, in: live)
    let attached = try AttachedZoom(for: live)
    let canvas = attached.canvas
    let boundsBefore = live.baseScene.bounds
    let before = try unmoved.map { name in
      try ArrangeStage.shown(name, on: canvas)
    }

    item.perform(in: live, zoom: attached.zoom)
    canvas.scene = live.baseScene

    try #require(stage.undoManager.steps == 1)
    #expect(live.baseScene.bounds != boundsBefore)
    for (name, point) in zip(unmoved, before) {
      let now = try ArrangeStage.shown(name, on: canvas)
      #expect(
        abs(now.x - point.x) < 0.5 && abs(now.y - point.y) < 0.5,
        "\(name) went from \(point) to \(now)",
      )
    }
    await stage.end()
  }
}
