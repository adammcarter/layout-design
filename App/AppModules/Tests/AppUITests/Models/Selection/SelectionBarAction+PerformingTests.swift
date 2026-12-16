import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CorePresets
import DiagramFiles
import Foundation
import Testing
@testable import AppUI

/// What the selection bar's controls do to the box, through a window following a real file:
/// one call each, one step, and nothing else moved.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct SelectionBarActionPerformingTests {
  private typealias Undo = LiveDiagramUndoTests

  /// Selects exactly the named item and carries the action out from a canvas that reads the
  /// window, which has committed nothing before.
  private static func perform(
    _ action: SelectionBarAction,
    on name: String,
    in stage: DropStage,
  ) async throws {
    let live = stage.live
    let zoom = try AttachedZoom(for: live)
    try ArrangeStage.select([name], in: live)
    try #require(stage.undoManager.steps == 0)
    action.perform(in: live, zoom: zoom.zoom)
  }

  // MARK: Kind

  @Test(arguments: [
    ("api", ShapePreset.datastore),
    ("api", .person),
    ("oval", .diamond),
    ("oval", .rounded),
    ("plain", .ellipse),
  ])
  func `a new kind saves the preset's look and name, and keeps the rest of the box`(
    name: String,
    kind: ShapePreset,
  ) async throws {
    let inFile = try SelectionStage.placed()
    let stage = try await DropStage.open(inFile)
    let live = stage.live
    let bytes = try stage.saved()

    try await Self.perform(.kind(kind), on: name, in: stage)

    var expected = try SelectionStage.shape(name, in: inFile)
    kind.apply(to: &expected)
    let changed = try SelectionStage.shape(name, in: live.diagram)
    #expect(stage.undoManager.steps == 1)
    #expect(changed == expected)
    #expect(changed.presetName?.rawValue == kind.word)
    let stored = try SelectionStage.shape(name, in: inFile)
    #expect(changed.title == stored.title)
    #expect(changed.position == stored.position)
    #expect(changed.size == stored.size)
    #expect(changed.container == stored.container)
    #expect(changed.badge == stored.badge)
    #expect(live.diagram.notes == inFile.notes)
    #expect(live.diagram.connectors == inFile.connectors)
    #expect(live.diagram.shapes.filter { $0.id.rawValue != name } == inFile.shapes.filter {
      $0.id.rawValue != name
    })
    #expect(try stage.reread() == live.diagram)
    #expect(live.words(for: .undo) == "Change Kind")
    #expect(try live.session.selection == [DropStage.identifier(name)])

    Undo.undo(live)
    #expect(try stage.saved() == bytes)
    await stage.end()
  }

  @Test
  func `a kind box keeps its title even when it reads the old kind's word`() async throws {
    let stage = try await DropStage.open(SelectionStage.placed())

    try await Self.perform(.kind(.queue), on: "api", in: stage)

    #expect(try SelectionStage.shape("api", in: stage.live.diagram).title == "Service")
    await stage.end()
  }

  @Test(arguments: [("api", ShapePreset.service), ("oval", .ellipse)])
  func `choosing the box's own kind saves nothing and records nothing`(
    name: String,
    kind: ShapePreset,
  ) async throws {
    let stage = try await DropStage.open(SelectionStage.placed())
    let bytes = try stage.saved()

    try await Self.perform(.kind(kind), on: name, in: stage)

    #expect(stage.undoManager.steps == 0)
    #expect(!stage.live.canUndo)
    #expect(try stage.saved() == bytes)
    await stage.end()
  }

  @Test
  func `choosing the kind a recoloured box already is keeps its colours`() async throws {
    var inFile = try SelectionStage.placed()
    var api = try SelectionStage.shape("api", in: inFile)
    ColorName.purple.apply(to: &api)
    inFile = try inFile.applying([.changeShape(api)])
    try #require(ShapePreset(describing: api) == .service)
    let stage = try await DropStage.open(inFile)
    let bytes = try stage.saved()

    try await Self.perform(.kind(.service), on: "api", in: stage)

    #expect(stage.undoManager.steps == 0)
    #expect(try SelectionStage.shape("api", in: stage.live.diagram) == api)
    #expect(try stage.saved() == bytes)
    await stage.end()
  }

  // MARK: Status

  @Test(arguments: [BadgePreset.new, .changed, .removed])
  func `a status gives the box the preset's badge and leaves its outline as saved`(
    status: BadgePreset,
  ) async throws {
    let inFile = try SelectionStage.placed()
    let stage = try await DropStage.open(inFile)
    let live = stage.live
    let bytes = try stage.saved()

    try await Self.perform(.status(status), on: "oval", in: stage)

    var expected = try SelectionStage.shape("oval", in: inFile)
    status.apply(to: &expected)
    let changed = try SelectionStage.shape("oval", in: live.diagram)
    #expect(stage.undoManager.steps == 1)
    #expect(changed == expected)
    #expect(changed.badge != nil)
    #expect(changed.isCrossedOut == (status == .removed))
    #expect(try changed.outline == SelectionStage.shape("oval", in: inFile).outline)
    #expect(live.words(for: .undo) == "Change Status")

    Undo.undo(live)
    #expect(try stage.saved() == bytes)
    await stage.end()
  }

  @Test
  func `choosing None takes the status away, outline as saved`() async throws {
    let inFile = try SelectionStage.placed()
    let stage = try await DropStage.open(inFile)
    let live = stage.live

    try await Self.perform(.status(nil), on: "api", in: stage)

    let changed = try SelectionStage.shape("api", in: live.diagram)
    var expected = try SelectionStage.shape("api", in: inFile)
    BadgePreset.clear(from: &expected)
    #expect(stage.undoManager.steps == 1)
    #expect(changed == expected)
    #expect(changed.badge == nil)
    #expect(!changed.isCrossedOut)
    #expect(live.words(for: .undo) == "Change Status")
    await stage.end()
  }

  @Test(arguments: [("api", BadgePreset?.some(.changed)), ("oval", nil)])
  func `choosing the box's own status saves nothing and records nothing`(
    name: String,
    status: BadgePreset?,
  ) async throws {
    let stage = try await DropStage.open(SelectionStage.placed())
    let bytes = try stage.saved()

    try await Self.perform(.status(status), on: name, in: stage)

    #expect(stage.undoManager.steps == 0)
    #expect(!stage.live.canUndo)
    #expect(try stage.saved() == bytes)
    await stage.end()
  }

  // MARK: Nothing moves by itself

  @Test(arguments: [
    ("api", SelectionBarAction.kind(.datastore)),
    ("oval", .kind(.diamond)),
    ("api", .status(.new)),
    ("oval", .status(.removed)),
  ])
  func `on a diagram never dragged, a new kind or status moves no other box and no note`(
    name: String,
    action: SelectionBarAction,
  ) async throws {
    let stage = try await DropStage.open(SelectionStage.unplaced())
    let live = stage.live
    let before = live.scene
    try #require(before.notes.count == 1)

    try await Self.perform(action, on: name, in: stage)

    #expect(stage.undoManager.steps == 1)
    var others = DropStage.frames(in: before)
    var othersAfter = DropStage.frames(in: live.scene)
    others[name] = nil
    othersAfter[name] = nil
    #expect(othersAfter == others)
    #expect(live.scene.notes.map(\.frame) == before.notes.map(\.frame))
    await stage.end()
  }

  // MARK: Add a note and Delete

  @Test
  func `the bar's Add a note pins a new note to the box and starts its text edit`() async throws {
    let stage = try await DropStage.open(SelectionStage.placed())
    let live = stage.live

    try await Self.perform(.addNote, on: "oval", in: stage)

    #expect(stage.undoManager.steps == 1)
    let note = try #require(live.diagram.notes.last)
    #expect(live.diagram.notes.count == 2)
    #expect(try note.pinnedTo == DropStage.identifier("oval"))
    #expect(note.text.isEmpty)
    #expect(live.session.textEdit?.item == note.id)
    #expect(live.words(for: .undo) == "Insert")
    await stage.end()
  }

  @Test
  func `the bar's Delete removes the box exactly as the Delete key does`() async throws {
    let byKey = try await DropStage.open(SelectionStage.placed())
    try ArrangeStage.select(["api"], in: byKey.live)
    byKey.live.perform(.delete)
    let keyBytes = try byKey.saved()
    await byKey.end()

    let stage = try await DropStage.open(SelectionStage.placed())
    try await Self.perform(.delete, on: "api", in: stage)

    #expect(stage.undoManager.steps == 1)
    #expect(try stage.saved() == keyBytes)
    #expect(!stage.live.diagram.shapes.contains { $0.id.rawValue == "api" })
    #expect(stage.live.session.selection.isEmpty)
    #expect(stage.live.words(for: .undo) == "Delete")
    await stage.end()
  }
}
