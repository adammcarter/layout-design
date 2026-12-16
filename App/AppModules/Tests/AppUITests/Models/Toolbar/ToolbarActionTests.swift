import AppKit
import CoreDiagram
import CoreGeometry
import Foundation
import Observation
import Testing
@testable import AppUI

/// The window toolbar's buttons: their order, titles, symbols and tooltips, and when each can
/// be chosen, read from the same table as the Insert menu and the Edit menu's words.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct ToolbarActionTests {
  /// One button as the brief spells it.
  struct Row: Sendable {
    let action: ToolbarAction
    let title: String
    let symbol: String
    let help: String
  }

  nonisolated static let rows = [
    Row(action: .box, title: "Box", symbol: "rectangle.badge.plus", help: "Add a box"),
    Row(action: .shape, title: "Shape", symbol: "square.on.circle", help: "Add a shape"),
    Row(action: .text, title: "Text", symbol: "textformat", help: "Add text"),
    Row(action: .note, title: "Note", symbol: "note.text", help: "Add a note"),
    Row(
      action: .connect,
      title: "Connect",
      symbol: "point.topleft.down.to.point.bottomright.curvepath",
      help: "Connect two boxes",
    ),
    Row(action: .undo, title: "Undo", symbol: "arrow.uturn.backward", help: "Undo"),
    Row(action: .redo, title: "Redo", symbol: "arrow.uturn.forward", help: "Redo"),
  ]

  @Test
  func `the middle group is Box, Shape, Text, Note and Connect; the trailing one Undo and Redo`() {
    #expect(ToolbarAction.adding == Self.rows.prefix(5).map(\.action))
    #expect(ToolbarAction.history == Self.rows.suffix(2).map(\.action))
  }

  @Test(arguments: rows)
  func `each button has its title, symbol and tooltip, with nothing to undo or redo`(row: Row) {
    #expect(row.action.title == row.title)
    #expect(row.action.symbolName == row.symbol)
    #expect(row.action.help(in: nil) == row.help)
    let live = LiveDiagram(diagram: Diagram(title: "Empty", direction: .down))
    #expect(row.action.help(in: live) == row.help)
  }

  @Test
  func `every symbol is a real system symbol`() {
    let symbols = (ToolbarAction.adding + ToolbarAction.history).compactMap(\.symbolName)
    #expect(symbols.count == 7)
    for symbol in symbols {
      #expect(NSImage(systemSymbolName: symbol, accessibilityDescription: nil) != nil, "\(symbol)")
    }
  }

  @Test
  func `the add buttons share their titles and symbols with the Insert menu`() {
    #expect(ToolbarAction.text.title == InsertItem.text.title)
    #expect(ToolbarAction.note.title == InsertItem.note.title)
    #expect(ToolbarAction.connect.title == InsertItem.connect.title)
    #expect(ToolbarAction.text.symbolName == InsertItem.text.symbolName)
    #expect(ToolbarAction.note.symbolName == InsertItem.note.symbolName)
    #expect(ToolbarAction.connect.symbolName == InsertItem.connect.symbolName)
    #expect(ToolbarAction.shape.symbolName == InsertItem.shapeMenuSymbol)
    #expect(ToolbarAction.shape.menuItems == InsertItem.shapes)
    for action in ToolbarAction.adding + ToolbarAction.history where action != .shape {
      #expect(action.menuItems.isEmpty, "\(action)")
    }
  }

  @Test
  func `the Undo and Redo tooltips name the step as the Edit menu does, and are plain with none`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    #expect(ToolbarAction.undo.help(in: live) == "Undo")
    #expect(ToolbarAction.redo.help(in: live) == "Redo")

    try LiveDiagramUndoTests.drop("a", by: Point(x: 30, y: 0), in: live)
    #expect(ToolbarAction.undo.help(in: live) == "Undo Move")
    #expect(ToolbarAction.redo.help(in: live) == "Redo")

    LiveDiagramUndoTests.undo(live)
    #expect(ToolbarAction.undo.help(in: live) == "Undo")
    #expect(ToolbarAction.redo.help(in: live) == "Redo Move")
    await stage.end()
  }

  @Test
  func `the Redo tooltip names typing after typing is undone`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: false))
    let live = stage.live
    let middle = try DropStage.middle(of: "a", in: live)
    live.pointer(.pressed(point: middle, slop: 3, extending: false))
    live.pointer(.released(point: middle))
    live.pointer(.doubleClicked(point: middle, slop: 3))
    live.textEdit(.ended(text: "Renamed"))
    #expect(ToolbarAction.undo.help(in: live) == "Undo Typing")

    LiveDiagramUndoTests.undo(live)

    #expect(ToolbarAction.redo.help(in: live) == "Redo Typing")
    await stage.end()
  }

  @Test
  func `with no diagram every button is dimmed`() {
    for action in ToolbarAction.adding + ToolbarAction.history {
      #expect(!action.isEnabled(in: nil), "\(action)")
    }
  }

  @Test
  func `each add button is dimmed exactly as its Insert menu twin`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    for names in [[], ["a"], ["a", "b"], ["a", "b", "c"]] {
      try LiveDiagramDeleteTests.select(names, in: live)
      #expect(ToolbarAction.box.isEnabled(in: live) == BoxMenuEntry.chooseKind
        .isEnabled(in: live))
      #expect(ToolbarAction.shape.isEnabled(in: live) == InsertItem.shapes[0].isEnabled(in: live))
      #expect(ToolbarAction.text.isEnabled(in: live) == InsertItem.text.isEnabled(in: live))
      #expect(ToolbarAction.note.isEnabled(in: live) == InsertItem.note.isEnabled(in: live))
      #expect(ToolbarAction.connect.isEnabled(in: live) == InsertItem.connect.isEnabled(in: live))
      #expect(ToolbarAction.connect.isEnabled(in: live) == (names.count == 2), "\(names)")
      #expect(ToolbarAction.box.isEnabled(in: live))
      #expect(ToolbarAction.shape.isEnabled(in: live))
      #expect(ToolbarAction.text.isEnabled(in: live))
      #expect(ToolbarAction.note.isEnabled(in: live))
    }
    await stage.end()
  }

  @Test
  func `while busy every button is dimmed, Undo included`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try LiveDiagramUndoTests.drop("a", by: Point(x: 30, y: 0), in: live)
    try LiveDiagramDeleteTests.select(["a", "b"], in: live)
    try #require(ToolbarAction.undo.isEnabled(in: live))
    try #require(ToolbarAction.connect.isEnabled(in: live))
    _ = try DropStage.drag("a", by: Point(x: 30, y: 30), in: live)
    try #require(live.canUndo)

    for action in ToolbarAction.adding + ToolbarAction.history {
      #expect(!action.isEnabled(in: live), "\(action)")
    }
    #expect(ToolbarAction.undo.help(in: live) == "Undo")
    await stage.end()
  }

  @Test
  func `the Undo and Redo buttons can be chosen as the history allows`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    #expect(!ToolbarAction.undo.isEnabled(in: live))
    #expect(!ToolbarAction.redo.isEnabled(in: live))

    try LiveDiagramUndoTests.drop("a", by: Point(x: 30, y: 0), in: live)
    #expect(ToolbarAction.undo.isEnabled(in: live))
    #expect(!ToolbarAction.redo.isEnabled(in: live))

    LiveDiagramUndoTests.undo(live)
    #expect(!ToolbarAction.undo.isEnabled(in: live))
    #expect(ToolbarAction.redo.isEnabled(in: live))
    await stage.end()
  }

  @Test
  func `a change of the model is seen by what the buttons report, with no refresh`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let changed = ObservedChange()
    withObservationTracking {
      _ = ToolbarAction.connect.isEnabled(in: live)
    } onChange: {
      changed.mark()
    }
    try #require(!ToolbarAction.connect.isEnabled(in: live))

    try LiveDiagramDeleteTests.select(["a", "b"], in: live)

    #expect(changed.isMarked)
    #expect(ToolbarAction.connect.isEnabled(in: live))

    let undoChanged = ObservedChange()
    withObservationTracking {
      _ = ToolbarAction.undo.isEnabled(in: live)
      _ = ToolbarAction.undo.help(in: live)
    } onChange: {
      undoChanged.mark()
    }
    try LiveDiagramUndoTests.drop("a", by: Point(x: 30, y: 0), in: live)
    #expect(undoChanged.isMarked)
    #expect(ToolbarAction.undo.isEnabled(in: live))
    await stage.end()
  }
}
