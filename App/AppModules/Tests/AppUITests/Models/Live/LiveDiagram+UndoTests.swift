import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Foundation
import Testing
@testable import AppUI

@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramUndoTests {
  /// The boxes waiting to be arranged, with a note on `a` that has no place either.
  private static func unplacedWithNote() throws -> Diagram {
    try DropStage.diagram(placed: false).applying([
      .addNote(
        DiagramNote(
          id: DropStage.identifier("note-1"),
          text: "Keeps beside a",
          pinnedTo: DropStage.identifier("a"),
          position: nil,
        ),
      ),
    ])
  }

  /// Drags the named box by the travel and lets go.
  static func drop(
    _ name: String,
    by travel: Point,
    in live: LiveDiagram,
  ) throws {
    let end = try DropStage.drag(name, by: travel, in: live)
    live.pointer(.released(point: end))
  }

  /// Undoes, as the Edit menu does.
  static func undo(_ live: LiveDiagram) {
    live.undo()
  }

  /// Redoes, as the Edit menu does.
  static func redo(_ live: LiveDiagram) {
    live.redo()
  }

  @Test
  func `undo puts every box and note back, as the same bytes, laid out automatically again`(
  ) async throws {
    let inFile = try Self.unplacedWithNote()
    let stage = try await DropStage.open(inFile)
    let live = stage.live
    let arranged = live.scene
    let bytes = try stage.saved()
    try Self.drop("a", by: Point(x: 40, y: 25), in: live)
    #expect(try stage.saved() != bytes)

    Self.undo(live)

    #expect(try stage.saved() == bytes)
    #expect(live.diagram == inFile)
    #expect(try live.scene == arranged.selecting([DropStage.identifier("a")]))
    await stage.end()
  }

  @Test
  func `redo after an undo gives the bytes the drop saved`() async throws {
    let stage = try await DropStage.open(Self.unplacedWithNote())
    let live = stage.live
    try Self.drop("a", by: Point(x: 40, y: 25), in: live)
    let dropped = try stage.saved()
    let afterDrop = live.diagram
    Self.undo(live)

    Self.redo(live)

    #expect(try stage.saved() == dropped)
    #expect(live.diagram == afterDrop)
    await stage.end()
  }

  @Test
  func `two drops undo one at a time and redo one at a time`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: false))
    let live = stage.live
    var bytes = try [stage.saved()]
    try Self.drop("a", by: Point(x: 30, y: 0), in: live)
    try bytes.append(stage.saved())
    try Self.drop("b", by: Point(x: 0, y: 50), in: live)
    try bytes.append(stage.saved())

    Self.undo(live)
    #expect(try stage.saved() == bytes[1])
    Self.undo(live)
    #expect(try stage.saved() == bytes[0])
    #expect(!live.canUndo)
    Self.redo(live)
    #expect(try stage.saved() == bytes[1])
    Self.redo(live)

    #expect(try stage.saved() == bytes[2])
    #expect(!live.canRedo)
    #expect(live.canUndo)
    #expect(Set(bytes).count == 3)
    await stage.end()
  }

  @Test
  func `undo and redo can be chosen as the history allows`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    #expect(!live.canUndo)
    #expect(!live.canRedo)

    try Self.drop("a", by: Point(x: 30, y: 0), in: live)
    #expect(live.canUndo)
    #expect(!live.canRedo)
    #expect(live.history.undoName == .move)
    Self.undo(live)

    #expect(!live.canUndo)
    #expect(live.canRedo)
    #expect(live.history.redoName == .move)
    await stage.end()
  }

  @Test
  func `an undo keeps only what still exists selected, and works the scene out once`(
  ) async throws {
    let inFile = try DropStage.diagram(placed: true)
    let measurer = MockTextMeasurer()
    let stage = try await DropStage.open(inFile, measurer: measurer)
    let live = stage.live
    var added = try #require(inFile.shapes.last)
    added.id = try DropStage.identifier("d")
    added.position = DiagramPosition(point: Point(x: 600, y: 0), isPlacedByPerson: true)
    live.commit([.addShape(added)], as: .insert)
    try ArrangeStage.select(["a", "d"], in: live)
    _ = live.scene
    let measuredBefore = measurer.timesMeasured

    Self.undo(live)
    let measuredAtUndo = measurer.timesMeasured
    _ = live.scene
    let measuredOnce = measurer.timesMeasured
    _ = live.scene

    #expect(live.diagram == inFile)
    #expect(try live.session.selection == [DropStage.identifier("a")])
    let oneBuild = MockTextMeasurer()
    _ = DiagramScene(diagram: inFile, measurer: oneBuild)
    #expect(measuredAtUndo == measuredBefore)
    #expect(measuredOnce - measuredBefore == oneBuild.timesMeasured)
    #expect(measurer.timesMeasured == measuredOnce)
    await stage.end()
  }
}
