import AppKit
import CoreDiagram
import CoreGeometry
import CorePresets
import DiagramFiles
import Foundation
import Testing
@testable import AppUI
@testable import CanvasView

/// The window's "Add a Box" popover: whether it is showing, what opens it, and what choosing a
/// kind in it does.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct AddBoxPopoverTests {
  @Test
  func `it starts hidden and toggles`() {
    let addBox = AddBoxPopover()
    #expect(!addBox.isShowing)
    addBox.toggle()
    #expect(addBox.isShowing)
    addBox.toggle()
    #expect(!addBox.isShowing)
  }

  @Test
  func `the Choose Kind item opens it when something can be inserted, and not with no diagram`(
  ) async throws {
    let none = AddBoxPopover()
    none.open(for: nil)
    #expect(!none.isShowing)

    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let addBox = AddBoxPopover()
    addBox.open(for: stage.live)
    #expect(addBox.isShowing)
    addBox.open(for: stage.live)
    #expect(addBox.isShowing)
    await stage.end()
  }

  @Test
  func `the Choose Kind item does not open it while busy`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    _ = try DropStage.drag("a", by: Point(x: 30, y: 30), in: stage.live)
    let addBox = AddBoxPopover()

    addBox.open(for: stage.live)

    #expect(!addBox.isShowing)
    await stage.end()
  }

  @Test(arguments: InsertItem.boxes)
  func `choosing a kind closes it and inserts that kind as the menu does`(
    item: InsertItem,
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let addBox = AddBoxPopover()
    addBox.toggle()

    addBox.choose(item, in: live, zoom: nil)

    #expect(!addBox.isShowing)
    let inFile = try DiagramFile.decode(stage.saved())
    let added = try #require(inFile.shapes.last)
    guard case let .box(preset) = item else {
      Issue.record("not a kind: \(item)")
      return
    }

    #expect(added.presetName?.rawValue == preset.word)
    #expect(live.words(for: .undo) == "Insert")
    #expect(live.session.textEdit?.item == added.id)
    await stage.end()
  }

  @Test
  func `choosing while nothing can be inserted only closes it`() async throws {
    let empty = AddBoxPopover()
    empty.toggle()
    empty.choose(.box(.service), in: nil, zoom: nil)
    #expect(!empty.isShowing)

    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let before = try stage.saved()
    _ = try DropStage.drag("a", by: Point(x: 30, y: 30), in: live)
    let addBox = AddBoxPopover()
    addBox.toggle()

    addBox.choose(.box(.service), in: live, zoom: nil)

    #expect(!addBox.isShowing)
    #expect(try stage.saved() == before)
    #expect(stage.undoManager.steps == 0)
    await stage.end()
  }

  @Test
  func `a kind chosen lands in the middle of what the canvas shows, holding it`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let attached = try AttachedZoom(for: live)

    AddBoxPopover().choose(.box(.service), in: live, zoom: attached.zoom)

    #expect(attached.canvas.following == .person)
    let shape = try #require(live.diagram.shapes.last)
    #expect(live.baseScene.shapes.first { $0.id == shape.id }?.frame.center == attached.middle)
    await stage.end()
  }
}
