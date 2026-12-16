import AppKit
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import SwiftUI
import Testing
@testable import AppUI

/// The Arrange menu's items: their titles, shortcuts and places in the menu, the step each
/// names, and when each can be chosen.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct ArrangeItemTests {
  /// One item as the menu spells it.
  struct Row: Sendable {
    let item: ArrangeItem
    let title: String
    let shortcut: KeyboardShortcut?
    let words: String
  }

  nonisolated static let rows = [
    Row(
      item: .bringToFront,
      title: "Bring to Front",
      shortcut: KeyboardShortcut("]", modifiers: [.command, .shift]),
      words: "Bring to Front",
    ),
    Row(
      item: .sendToBack,
      title: "Send to Back",
      shortcut: KeyboardShortcut("[", modifiers: [.command, .shift]),
      words: "Send to Back",
    ),
    Row(item: .align(.left), title: "Left", shortcut: nil, words: "Align"),
    Row(item: .align(.centre), title: "Centre", shortcut: nil, words: "Align"),
    Row(item: .align(.right), title: "Right", shortcut: nil, words: "Align"),
    Row(item: .align(.top), title: "Top", shortcut: nil, words: "Align"),
    Row(item: .align(.middle), title: "Middle", shortcut: nil, words: "Align"),
    Row(item: .align(.bottom), title: "Bottom", shortcut: nil, words: "Align"),
    Row(item: .distribute(.horizontal), title: "Horizontally", shortcut: nil, words: "Distribute"),
    Row(item: .distribute(.vertical), title: "Vertically", shortcut: nil, words: "Distribute"),
    Row(
      item: .tidyUp,
      title: "Tidy Up",
      shortcut: KeyboardShortcut("l", modifiers: [.command, .option]),
      words: "Tidy Up",
    ),
    Row(
      item: .group,
      title: "Group",
      shortcut: KeyboardShortcut("g", modifiers: .command),
      words: "Group",
    ),
    Row(
      item: .ungroup,
      title: "Ungroup",
      shortcut: KeyboardShortcut("g", modifiers: [.command, .shift]),
      words: "Ungroup",
    ),
  ]

  /// The keys that the system's Find Next and Find Previous also use.
  static let findShortcuts = [
    KeyboardShortcut("g", modifiers: .command),
    KeyboardShortcut("g", modifiers: [.command, .shift]),
  ]

  @Test
  func `the menu is front and back, Align and Distribute, then Tidy Up, Group and Ungroup`() {
    let expected: [ArrangeMenuEntry] = [
      .item(.bringToFront),
      .item(.sendToBack),
      .divider,
      .submenu("Align", [
        .item(.align(.left)),
        .item(.align(.centre)),
        .item(.align(.right)),
        .divider,
        .item(.align(.top)),
        .item(.align(.middle)),
        .item(.align(.bottom)),
      ]),
      .submenu("Distribute", [.item(.distribute(.horizontal)), .item(.distribute(.vertical))]),
      .divider,
      .item(.tidyUp),
      .item(.group),
      .item(.ungroup),
    ]

    #expect(ArrangeMenuEntry.all == expected)
    #expect(ArrangeItem.all == Self.rows.map(\.item))
  }

  @Test(arguments: rows)
  func `each item has its title, shortcut and step words`(row: Row) {
    #expect(row.item.title == row.title)
    #expect(row.item.shortcut == row.shortcut)
    #expect(LiveDiagram.words(for: row.item.stepName) == row.words)
  }

  @Test
  func `shortcuts are unique, clash with no Insert or zoom item, nor an Edit item but Find's`() {
    let shortcuts = ArrangeItem.all.compactMap(\.shortcut)
    let inserts = InsertItem.all.compactMap(\.shortcut) + BoxMenuEntry.all.compactMap(\.shortcut)
    #expect(shortcuts.count == 5)
    #expect(Set(shortcuts).count == shortcuts.count)
    for shortcut in shortcuts {
      #expect(!inserts.contains(shortcut))
      #expect(!InsertItemTests.zoomShortcuts.contains(shortcut))
    }
    #expect(shortcuts.filter(InsertItemTests.editShortcuts.contains) == Self.findShortcuts)
  }

  @Test
  func `with no diagram in front every item is dimmed`() {
    for item in ArrangeItem.all {
      #expect(!item.isEnabled(in: nil), "\(item)")
    }
  }

  /// A selection and the items it leaves enabled.
  struct Enabling: Sendable, CustomTestStringConvertible {
    let selected: [String]
    let enabled: [ArrangeItem]

    var testDescription: String {
      selected.isEmpty ? "nothing selected" : selected.joined(separator: ", ")
    }
  }

  nonisolated static let enablings = [
    Enabling(selected: [], enabled: [.tidyUp]),
    Enabling(selected: ["c"], enabled: [.sendToBack, .group]),
    Enabling(selected: ["a"], enabled: [.bringToFront, .group]),
    Enabling(selected: ["g"], enabled: [.bringToFront, .tidyUp, .ungroup]),
    Enabling(
      selected: ["a", "b"],
      enabled: [.bringToFront, .align(.left), .align(.centre), .align(.right), .tidyUp, .group],
    ),
    Enabling(selected: ["b", "c"], enabled: [.sendToBack] + ArrangeItem.aligns + [.tidyUp]),
    Enabling(
      selected: ["a", "b", "c"],
      enabled: ArrangeItem.aligns + ArrangeItem.distributes + [.tidyUp],
    ),
    Enabling(selected: ["g", "c"], enabled: ArrangeItem.aligns + [.tidyUp, .group, .ungroup]),
  ]

  @Test(arguments: enablings)
  func `an item is enabled exactly when it would change the selection`(
    enabling: Enabling,
  ) async throws {
    let stage = try await DropStage.open(ArrangeStage.grouped())
    let live = stage.live
    if !enabling.selected.isEmpty {
      try ArrangeStage.select(enabling.selected, in: live)
    }

    let enabled = ArrangeItem.all.filter { $0.isEnabled(in: live) }

    #expect(enabled == enabling.enabled)
    await stage.end()
  }

  @Test
  func `while busy every item is dimmed`() async throws {
    let stage = try await DropStage.open(ArrangeStage.grouped())
    let live = stage.live
    try ArrangeStage.select(["a", "b", "c"], in: live)
    try #require(ArrangeItem.all.filter { $0.isEnabled(in: live) }.count == 9)
    _ = try DropStage.drag("c", by: Point(x: 30, y: 30), in: live)

    for item in ArrangeItem.all {
      #expect(!item.isEnabled(in: live), "\(item)")
    }
    await stage.end()
  }
}
