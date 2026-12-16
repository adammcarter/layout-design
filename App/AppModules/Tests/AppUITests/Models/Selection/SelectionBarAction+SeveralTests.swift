import CoreDiagram
import CorePresets
import Foundation
import Testing
@testable import AppUI

/// The selection bar's Status over several things at once, and its controls doing nothing while
/// they are dimmed, through a window following a real file.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct SelectionBarActionSeveralTests {
  /// Box `api`, the ellipse `oval`, the text `words`, the arrow `api--oval` and `note-1`.
  private static let everything = ["api", "oval", "words", "api--oval", "note-1"]

  /// Selects exactly the named items and carries the action out from a canvas that reads the
  /// window.
  private static func perform(
    _ action: SelectionBarAction,
    on names: [String],
    in stage: DropStage,
  ) async throws {
    let live = stage.live
    let zoom = try AttachedZoom(for: live)
    try ArrangeStage.select(names, in: live)
    action.perform(in: live, zoom: zoom.zoom)
  }

  @Test(arguments: [BadgePreset.new, .changed, .removed])
  func `a status reaches every selected shape and arrow in one step, and leaves the note`(
    status: BadgePreset,
  ) async throws {
    let inFile = try SelectionStage.placed()
    let stage = try await DropStage.open(inFile)
    let live = stage.live
    let bytes = try stage.saved()

    try await Self.perform(.status(status), on: Self.everything, in: stage)

    #expect(stage.undoManager.steps == 1)
    for name in ["api", "oval", "words"] {
      var expected = try SelectionStage.shape(name, in: inFile)
      status.apply(to: &expected)
      #expect(try SelectionStage.shape(name, in: live.diagram) == expected, "\(name)")
    }
    var arrow = try #require(inFile.connectors.first)
    status.apply(to: &arrow)
    #expect(live.diagram.connectors == [arrow])
    #expect(live.diagram.notes == inFile.notes)
    #expect(try SelectionStage.shape("g", in: live.diagram) == SelectionStage.shape(
      "g",
      in: inFile,
    ))
    #expect(live.words(for: .undo) == "Change Status")

    LiveDiagramUndoTests.undo(live)
    #expect(try stage.saved() == bytes)
    await stage.end()
  }

  @Test
  func `choosing None takes every selected status away in one step`() async throws {
    let stage = try await DropStage.open(SelectionStage.placed())
    let live = stage.live
    try await Self.perform(.status(.removed), on: ["oval", "api--oval"], in: stage)
    try #require(stage.undoManager.steps == 1)

    try await Self.perform(.status(nil), on: Self.everything, in: stage)

    #expect(stage.undoManager.steps == 2)
    #expect(live.diagram.shapes.allSatisfy { $0.badge == nil && !$0.isCrossedOut })
    #expect(live.diagram.connectors.allSatisfy { $0.badge == nil && !$0.isCrossedOut })
    #expect(live.words(for: .undo) == "Change Status")
    await stage.end()
  }

  @Test
  func `a status they all show already saves nothing`() async throws {
    let stage = try await DropStage.open(SelectionStage.placed())

    try await Self.perform(.status(nil), on: ["oval", "words", "api--oval"], in: stage)

    #expect(stage.undoManager.steps == 0)
    #expect(!stage.live.canUndo)
    await stage.end()
  }

  @Test
  func `on a diagram never dragged, a status on several moves nothing`() async throws {
    let stage = try await DropStage.open(SelectionStage.unplaced())
    let live = stage.live
    let before = live.scene

    try await Self.perform(.status(.new), on: ["api", "worker", "api--oval"], in: stage)

    #expect(stage.undoManager.steps == 1)
    #expect(DropStage.frames(in: live.scene) == DropStage.frames(in: before))
    #expect(live.scene.notes.map(\.frame) == before.notes.map(\.frame))
    await stage.end()
  }
}
