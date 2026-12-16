import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CorePresets
import SwiftUI
import Testing
@testable import AppUI

/// The Insert menu's items: their titles, symbols and shortcuts, the title each new shape
/// starts with, and when each can be chosen.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct InsertItemTests {
  /// One row of the menu.
  struct Row: Sendable {
    let item: InsertItem
    let title: String
    let symbol: String?
    let shortcut: Character?
  }

  nonisolated static let rows = [
    Row(item: .box(.person), title: "Person", symbol: "person", shortcut: nil),
    Row(item: .box(.client), title: "Client", symbol: "macwindow", shortcut: nil),
    Row(item: .box(.service), title: "Service", symbol: "hexagon", shortcut: nil),
    Row(item: .box(.datastore), title: "Datastore", symbol: "cylinder", shortcut: nil),
    Row(item: .box(.queue), title: "Queue", symbol: "tray.2", shortcut: nil),
    Row(item: .box(.external), title: "External", symbol: "cloud", shortcut: nil),
    Row(item: .box(.component), title: "Component", symbol: "puzzlepiece.extension", shortcut: nil),
    Row(item: .box(.group), title: "Group", symbol: "square.dashed", shortcut: nil),
    Row(item: .shape(.rectangle), title: "Rectangle", symbol: nil, shortcut: "2"),
    Row(item: .shape(.rounded), title: "Rounded Rectangle", symbol: nil, shortcut: nil),
    Row(item: .shape(.ellipse), title: "Ellipse", symbol: nil, shortcut: nil),
    Row(item: .shape(.diamond), title: "Diamond", symbol: nil, shortcut: nil),
    Row(item: .text, title: "Text", symbol: "textformat", shortcut: "3"),
    Row(item: .note, title: "Note", symbol: "note.text", shortcut: "4"),
    Row(
      item: .connect,
      title: "Connect",
      symbol: "point.topleft.down.to.point.bottomright.curvepath",
      shortcut: "5",
    ),
  ]

  /// The shortcuts the View menu's zoom commands take.
  static let zoomShortcuts = [
    KeyboardShortcut("+", modifiers: .command),
    KeyboardShortcut("-", modifiers: .command),
    KeyboardShortcut("0", modifiers: .command),
    KeyboardShortcut("1", modifiers: .command),
  ]

  /// The shortcuts of the system's own Edit menu.
  static let editShortcuts = [
    KeyboardShortcut("z", modifiers: .command),
    KeyboardShortcut("z", modifiers: [.command, .shift]),
    KeyboardShortcut("x", modifiers: .command),
    KeyboardShortcut("c", modifiers: .command),
    KeyboardShortcut("v", modifiers: .command),
    KeyboardShortcut("v", modifiers: [.command, .option, .shift]),
    KeyboardShortcut("a", modifiers: .command),
    KeyboardShortcut("f", modifiers: .command),
    KeyboardShortcut("g", modifiers: .command),
    KeyboardShortcut("g", modifiers: [.command, .shift]),
    KeyboardShortcut("e", modifiers: .command),
    KeyboardShortcut("j", modifiers: .command),
    KeyboardShortcut(":", modifiers: .command),
    KeyboardShortcut(";", modifiers: .command),
    KeyboardShortcut(" ", modifiers: [.command, .control]),
  ]

  @Test
  func `the menu is the eight kinds, the four shapes, then Text, Note and Connect, in order`() {
    #expect(InsertItem.all == Self.rows.map(\.item))
    #expect(InsertItem.boxes == Array(Self.rows.prefix(8).map(\.item)))
    #expect(InsertItem.shapes == Array(Self.rows.dropFirst(8).prefix(4).map(\.item)))
  }

  @Test(arguments: rows)
  func `each item has its title, symbol and shortcut as the skeleton spells them`(row: Row) {
    #expect(row.item.title == row.title)
    #expect(row.item.symbolName == row.symbol)
    let shortcut = row.shortcut.map { key in
      KeyboardShortcut(KeyEquivalent(key), modifiers: [.command, .option])
    }
    #expect(row.item.shortcut == shortcut)
  }

  @Test
  func `shortcuts are unique, clash with no zoom or Edit item, Choose Kind has ⌥⌘1, 6 is free`() {
    let shortcuts = InsertItem.all.compactMap(\.shortcut) + BoxMenuEntry.all.compactMap(\.shortcut)
    #expect(shortcuts.count == 5)
    #expect(Set(shortcuts).count == shortcuts.count)
    for shortcut in shortcuts {
      #expect(!Self.zoomShortcuts.contains(shortcut))
      #expect(!Self.editShortcuts.contains(shortcut))
    }
    #expect(BoxMenuEntry.chooseKind.shortcut == KeyboardShortcut(
      "1",
      modifiers: [.command, .option],
    ))
    #expect(!shortcuts.contains(KeyboardShortcut("6", modifiers: [.command, .option])))
  }

  @Test
  func `every symbol is a real system symbol, the Shape submenu's included`() {
    let symbols = InsertItem.all.compactMap(\.symbolName) + [InsertItem.shapeMenuSymbol]
    #expect(symbols.count == 12)
    for symbol in symbols {
      #expect(NSImage(systemSymbolName: symbol, accessibilityDescription: nil) != nil, "\(symbol)")
    }
  }

  @Test(arguments: [
    ShapePreset.person,
    .client,
    .service,
    .datastore,
    .queue,
    .external,
    .component
  ])
  func `a kind's symbol is the one its box is drawn with`(preset: ShapePreset) throws {
    let shape = try preset.makeShape(
      id: ItemIdentifier(validating: "x"),
      title: "",
      subtitle: "",
      detail: "",
      container: nil,
    )
    #expect(InsertItem.box(preset).symbolName == shape.icon?.symbolName)
  }

  @Test(
    arguments: [
      (ShapePreset.person, "Person"),
      (.datastore, "Datastore"),
      (.external, "External"),
      (.group, "Group"),
      (.rectangle, ""),
      (.rounded, ""),
      (.ellipse, ""),
      (.diamond, ""),
      (.text, "Text"),
    ],
  )
  func `a new shape starts named as its kind, a text as Text, and a plain shape untitled`(
    preset: ShapePreset,
    title: String,
  ) {
    #expect(InsertItem.startingTitle(for: preset) == title)
  }

  @Test
  func `with no diagram in front every item is dimmed`() {
    for item in InsertItem.all {
      #expect(!item.isEnabled(in: nil), "\(item)")
    }
  }

  @Test
  func `at rest every insert can be chosen, and Connect only with exactly two boxes selected`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let inserts = InsertItem.all.filter { $0 != .connect }

    #expect(inserts.allSatisfy { $0.isEnabled(in: live) })
    #expect(!InsertItem.connect.isEnabled(in: live))
    try LiveDiagramDeleteTests.select(["a"], in: live)
    #expect(!InsertItem.connect.isEnabled(in: live))
    try LiveDiagramDeleteTests.select(["a", "b"], in: live)
    #expect(InsertItem.connect.isEnabled(in: live))
    try LiveDiagramDeleteTests.select(["a", "b", "c"], in: live)
    #expect(!InsertItem.connect.isEnabled(in: live))
    await stage.end()
  }

  @Test
  func `while busy every item is dimmed`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try LiveDiagramDeleteTests.select(["a", "b"], in: live)
    try #require(InsertItem.connect.isEnabled(in: live))
    _ = try DropStage.drag("a", by: Point(x: 30, y: 30), in: live)

    for item in InsertItem.all {
      #expect(!item.isEnabled(in: live), "\(item)")
    }
    await stage.end()
  }
}
