import AppKit
import CoreDiagram
import CoreGeometry
import DiagramFiles
import Foundation
import Testing
@testable import AppUI
@testable import CanvasView

/// Each toolbar button does what its Insert or Edit menu twin does.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct ToolbarActionPerformingTests {
  @Test(arguments: [ToolbarAction.text, .note, .connect])
  func `the Text, Note and Connect buttons each save what their Insert item does`(
    action: ToolbarAction,
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try LiveDiagramDeleteTests.select(["a", "b"], in: live)
    let before = try DiagramFile.decode(stage.saved())

    action.perform(in: live, zoom: nil, addBox: AddBoxPopover())

    let after = try DiagramFile.decode(stage.saved())
    switch action {
    case .text:
      #expect(after.shapes.count == before.shapes.count + 1)
      #expect(after.shapes.last?.presetName?.rawValue == "text")
    case .note:
      #expect(after.notes.count == before.notes.count + 1)
    case .connect:
      #expect(after.connectors.count == before.connectors.count + 1)
    case .box, .shape, .undo, .redo, .agents:
      Issue.record("not an insert: \(action)")
    }
    #expect(live.words(for: .undo) == "Insert")
    await stage.end()
  }

  @Test(arguments: InsertItem.shapes)
  func `each of Shape's menu items saves its shape`(item: InsertItem) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let before = try DiagramFile.decode(stage.saved())
    let chosen = try #require(ToolbarAction.shape.menuItems.first { $0 == item })

    chosen.perform(in: live, zoom: nil)

    let after = try DiagramFile.decode(stage.saved())
    #expect(after.shapes.count == before.shapes.count + 1)
    guard case let .shape(preset) = item else {
      Issue.record("not a shape: \(item)")
      return
    }

    #expect(after.shapes.last?.presetName?.rawValue == preset.word)
    await stage.end()
  }

  @Test
  func `the Undo and Redo buttons take the window's diagram back and forward, as bytes`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let before = try stage.saved()
    try LiveDiagramUndoTests.drop("a", by: Point(x: 30, y: 0), in: live)
    let after = try stage.saved()
    try #require(after != before)

    ToolbarAction.undo.perform(in: live, zoom: nil, addBox: AddBoxPopover())
    #expect(try stage.saved() == before)

    ToolbarAction.redo.perform(in: live, zoom: nil, addBox: AddBoxPopover())
    #expect(try stage.saved() == after)
    await stage.end()
  }

  @Test
  func `the Box button toggles the window's popover`() {
    let live = LiveDiagram(diagram: Diagram(title: "Empty", direction: .down))
    let addBox = AddBoxPopover()
    #expect(!addBox.isShowing)

    ToolbarAction.box.perform(in: live, zoom: nil, addBox: addBox)
    #expect(addBox.isShowing)

    ToolbarAction.box.perform(in: live, zoom: nil, addBox: addBox)
    #expect(!addBox.isShowing)
  }

  @Test(arguments: [ToolbarAction.text, .note])
  func `the Text and Note buttons land in the middle of what the canvas shows, holding it`(
    action: ToolbarAction,
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let attached = try AttachedZoom(for: live)

    action.perform(in: live, zoom: attached.zoom, addBox: AddBoxPopover())

    #expect(attached.canvas.following == .person)
    let scene = live.baseScene
    if action == .note {
      let note = try #require(live.diagram.notes.last)
      #expect(scene.notes.first { $0.id == note.id }?.frame.center == attached.middle)
    } else {
      let shape = try #require(live.diagram.shapes.last)
      #expect(scene.shapes.first { $0.id == shape.id }?.frame.center == attached.middle)
    }
    await stage.end()
  }

  @Test(arguments: ToolbarAction.history)
  func `the Undo and Redo buttons hold the canvas where it is, as the Edit menu does`(
    action: ToolbarAction,
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try LiveDiagramUndoTests.drop("a", by: Point(x: 30, y: 0), in: live)
    if action == .redo {
      LiveDiagramUndoTests.undo(live)
    }
    let attached = try AttachedZoom(for: live)
    let before = live.diagram

    action.perform(in: live, zoom: attached.zoom, addBox: AddBoxPopover())

    #expect(attached.canvas.following == .person)
    #expect(live.diagram != before)
    await stage.end()
  }
}
