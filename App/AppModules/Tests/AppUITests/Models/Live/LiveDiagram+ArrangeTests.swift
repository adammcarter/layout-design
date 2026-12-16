import AppKit
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import DiagramFiles
import Foundation
import Testing
@testable import AppUI

/// The Arrange menu's commands through the window: what each selects afterwards, and nothing
/// while the window is busy.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramArrangeTests {
  /// Carries the item out on the window's diagram, as the menu does with no canvas.
  static func choose(
    _ item: ArrangeItem,
    in live: LiveDiagram,
  ) {
    item.perform(in: live, zoom: nil)
  }

  @Test
  func `a new group alone is selected and its name is being edited`() async throws {
    let stage = try await DropStage.open(ArrangeStage.grouped())
    let live = stage.live
    try ArrangeStage.select(["c"], in: live)

    Self.choose(.group, in: live)

    let inFile = try DiagramFile.decode(stage.saved())
    let group = try #require(inFile.shapes.first { $0.id.rawValue == "group" })
    #expect(group.title == "Group")
    #expect(group.form == .frame)
    #expect(group.presetName?.rawValue == "group")
    #expect(inFile.shapes.map(\.id.rawValue) == ["g", "a", "b", "group", "c"])
    #expect(inFile.shapes.last?.container == group.id)
    #expect(live.session.selection == [group.id])
    #expect(live.session.textEdit?.item == group.id)
    #expect(live.scene.textEditor?.text == "Group")
    #expect(live.words(for: .undo) == "Group")
    await stage.end()
  }

  @Test
  func `after an ungroup what the group held is selected`() async throws {
    let stage = try await DropStage.open(ArrangeStage.grouped())
    let live = stage.live
    try ArrangeStage.select(["g"], in: live)

    Self.choose(.ungroup, in: live)

    let inFile = try DiagramFile.decode(stage.saved())
    #expect(inFile.shapes.map(\.id.rawValue) == ["a", "b", "c"])
    #expect(inFile.shapes.allSatisfy { $0.container == nil })
    #expect(try live.session.selection == Set(["a", "b"].map(DropStage.identifier)))
    #expect(live.words(for: .undo) == "Ungroup")
    await stage.end()
  }

  @Test
  func `group and then ungroup give the bytes before`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let before = try stage.saved()
    try ArrangeStage.select(["a", "b"], in: live)

    Self.choose(.group, in: live)
    live.textEdit(.cancelled)
    let group = try DropStage.identifier("group")
    try #require(live.diagram.shapes.contains { $0.id == group })
    try ArrangeStage.select(["group"], in: live)
    Self.choose(.ungroup, in: live)

    #expect(try stage.saved() == before)
    await stage.end()
  }

  @Test
  func `nothing is arranged while a drag is under way`() async throws {
    let stage = try await DropStage.open(ArrangeStage.grouped())
    let live = stage.live
    _ = try DropStage.drag("c", by: Point(x: 30, y: 30), in: live)

    let saved = try await stage.edits {
      for item in ArrangeItem.all {
        try ArrangeStage.select(ArrangeStage.selection(for: item), in: live)
        #expect(!item.isEnabled(in: live), "\(item)")
        switch item {
        case .bringToFront: live.reorder(.front)
        case .sendToBack: live.reorder(.back)
        case let .align(line): live.align(line)
        case let .distribute(axis): live.distribute(axis)
        case .tidyUp: live.tidyUp()
        case .group: live.groupSelection()
        case .ungroup: live.ungroupSelection()
        }
      }
    }

    #expect(saved.isEmpty)
    #expect(live.words(for: .undo) == nil)
    await stage.end()
  }
}
