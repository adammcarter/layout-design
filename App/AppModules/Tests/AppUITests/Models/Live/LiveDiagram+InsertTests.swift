import AppKit
import CanvasView
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CorePresets
import DiagramFiles
import Foundation
import Testing
@testable import AppUI

@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramInsertTests {
  private typealias Undo = LiveDiagramUndoTests

  /// What the window shows: a part of the scene well away from the boxes.
  static let shown = Rect(x: 600, y: 300, width: 400, height: 300)

  /// Inserts the preset around the middle of what the window shows.
  static func insert(
    _ preset: ShapePreset,
    in live: LiveDiagram,
    visibleArea: Rect? = shown,
  ) async {
    live.insert(preset, visibleArea: visibleArea)
  }

  /// The shape the preset makes, with the id, as a new one starts.
  static func made(
    _ preset: ShapePreset,
    id: ItemIdentifier,
  ) -> DiagramShape {
    preset.makeShape(
      id: id,
      title: InsertItem.startingTitle(for: preset),
      subtitle: "",
      detail: "",
      container: nil,
    )
  }

  @Test(arguments: ShapePreset.allCases)
  func `an insert saves one call: the preset's shape, alone selected, its title edited, Insert`(
    preset: ShapePreset,
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let before = try stage.saved()

    await Self.insert(preset, in: live)

    #expect(stage.undoManager.steps == 1)
    let inFile = try DiagramFile.decode(stage.saved())
    #expect(live.diagram == inFile)
    let added = try #require(inFile.shapes.last)
    var expected = Self.made(preset, id: added.id)
    expected.position = added.position
    #expect(added == expected)
    #expect(added.presetName?.rawValue == preset.word)
    #expect(added.position?.isPlacedByPerson == true)
    #expect(DropStage.frames(in: live.baseScene)[added.id.rawValue]?.center == Self.shown.center)
    #expect(live.session.selection == [added.id])
    #expect(live.session.textEdit?.item == added.id)
    #expect(live.session.textEdit?.text == InsertItem.startingTitle(for: preset))
    #expect(live.scene.textEditor?.item == added.id)
    #expect(live.scene.textEditor?.text == InsertItem.startingTitle(for: preset))
    #expect(live.words(for: .undo) == "Insert")

    live.textEdit(.cancelled)
    let after = try stage.saved()
    Undo.undo(live)
    #expect(try stage.saved() == before)
    #expect(live.words(for: .redo) == "Insert")
    Undo.redo(live)
    #expect(try stage.saved() == after)
    await stage.end()
  }

  @Test
  func `a name typed then Return is a second step, and two undos give the bytes before`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: false))
    let live = stage.live
    let before = try stage.saved()
    await Self.insert(.service, in: live)
    let id = try DropStage.identifier("service")
    try #require(live.session.textEdit?.item == id)

    live.textEdit(.changed(text: "Orders"))
    live.textEdit(.ended(text: "Orders"))

    let inFile = try DiagramFile.decode(stage.saved())
    #expect(inFile.shapes.last?.id == id)
    #expect(inFile.shapes.last?.title == "Orders")
    #expect(live.words(for: .undo) == "Typing")
    Undo.undo(live)
    #expect(live.words(for: .undo) == "Insert")
    Undo.undo(live)
    #expect(try stage.saved() == before)
    await stage.end()
  }

  @Test
  func `a note starts empty, alone selected and being edited, named Insert`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live

    live.insertNote(visibleArea: Self.shown)

    let inFile = try DiagramFile.decode(stage.saved())
    let note = try #require(inFile.notes.last)
    #expect(note.id.rawValue == "note-1")
    #expect(note.text.isEmpty)
    #expect(note.pinnedTo == nil)
    #expect(live.session.selection == [note.id])
    #expect(live.session.textEdit?.item == note.id)
    #expect(live.scene.textEditor?.item == note.id)
    #expect(live.scene.textEditor?.text == "")
    #expect(live.words(for: .undo) == "Insert")
    await stage.end()
  }

  @Test
  func `a note with one box selected is pinned to it`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try LiveDiagramDeleteTests.select(["b"], in: live)

    live.insertNote(visibleArea: Self.shown)

    let note = try #require(live.diagram.notes.last)
    #expect(try note.pinnedTo == (DropStage.identifier("b")))
    #expect(live.session.textEdit?.item == note.id)
    await stage.end()
  }

  @Test
  func `connect joins the two selected boxes with a plain arrow, selected, named Insert`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let before = try stage.saved()
    try LiveDiagramDeleteTests.select(["c", "b"], in: live)
    try #require(live.canConnect)

    live.connectSelection()

    #expect(stage.undoManager.steps == 1)
    let connector = try #require(live.diagram.connectors.last)
    let plain = try ConnectorPreset.plain.makeConnector(
      id: DropStage.identifier("b--c"),
      from: DropStage.identifier("b"),
      to: DropStage.identifier("c"),
      label: "",
      subtitle: "",
    )
    #expect(connector == plain)
    #expect(live.session.selection == [connector.id])
    #expect(live.session.textEdit == nil)
    #expect(live.words(for: .undo) == "Insert")
    Undo.undo(live)
    #expect(try stage.saved() == before)
    await stage.end()
  }

  @Test
  func `connect is not offered, and does nothing, unless exactly two boxes are selected`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try LiveDiagramDeleteTests.select(["a"], in: live)

    let saved = try await stage.edits {
      live.connectSelection()
    }

    #expect(!live.canConnect)
    #expect(saved.isEmpty)
    #expect(!live.canUndo)
    await stage.end()
  }

  @Test
  func `with no visible area known the insert lands around the middle of the drawing`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let scene = live.baseScene
    let middle = try #require(scene.bounds).center
    let expected = try #require(
      CanvasSession().insertion(
        of: Self.made(.service, id: DropStage.identifier("template")),
        around: middle,
        on: scene,
        of: live.diagram,
        measurer: MockTextMeasurer(),
      ),
    )

    await Self.insert(.service, in: live, visibleArea: nil)

    #expect(live.diagram.shapes.last?.position != nil)
    #expect(try DropStage.diagram(placed: true).applying(expected.edits) == live.diagram)
    await stage.end()
  }

  @Test
  func `an item of the menu inserts through the window's diagram, and not while it is busy`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live

    InsertItem.text.perform(in: live, zoom: nil)
    InsertItem.box(.queue).perform(in: live, zoom: nil)

    #expect(live.diagram.shapes.last?.id.rawValue == "text")
    #expect(!live.diagram.shapes.contains { $0.presetName?.rawValue == "queue" })
    #expect(live.session.textEdit?.text == "Text")
    await stage.end()
  }
}
