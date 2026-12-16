import CoreGeometry
import SwiftUI
import Testing
@testable import AppUI

/// Insert ▸ Box: Choose Kind…, which opens the window's "Add a Box" popover, then the eight
/// kinds as the Insert menu's table gives them.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct BoxMenuEntryTests {
  @Test
  func `the submenu is Choose Kind, then the eight kinds in order`() {
    #expect(BoxMenuEntry.all == [.chooseKind] + InsertItem.boxes.map(BoxMenuEntry.kind))
  }

  @Test
  func `the Choose Kind item has its title, no symbol and Option-Command 1`() {
    #expect(BoxMenuEntry.chooseKind.title == "Choose Kind…")
    #expect(BoxMenuEntry.chooseKind.symbolName == nil)
    #expect(BoxMenuEntry.chooseKind.shortcut == KeyboardShortcut(
      "1",
      modifiers: [.command, .option],
    ))
  }

  @Test(arguments: InsertItem.boxes)
  func `a kind's entry is its Insert item's title, symbol and shortcut`(item: InsertItem) {
    let entry = BoxMenuEntry.kind(item)
    #expect(entry.title == item.title)
    #expect(entry.symbolName == item.symbolName)
    #expect(entry.shortcut == item.shortcut)
  }

  @Test
  func `every entry is dimmed with no diagram`() {
    for entry in BoxMenuEntry.all {
      #expect(!entry.isEnabled(in: nil), "\(entry)")
    }
  }

  @Test
  func `the Choose Kind item can be chosen at rest and is dimmed while busy, as its kinds are`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    #expect(BoxMenuEntry.all.allSatisfy { $0.isEnabled(in: live) })
    _ = try DropStage.drag("a", by: Point(x: 30, y: 30), in: live)
    for entry in BoxMenuEntry.all {
      #expect(!entry.isEnabled(in: live), "\(entry)")
    }
    await stage.end()
  }
}
