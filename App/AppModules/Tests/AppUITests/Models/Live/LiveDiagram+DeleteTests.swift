import CanvasView
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import DiagramFiles
import Foundation
import Testing
@testable import AppUI

@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramDeleteTests {
  private typealias Undo = LiveDiagramUndoTests

  /// Clicks each named box's middle in turn, Shift held after the first.
  static func select(
    _ names: [String],
    in live: LiveDiagram,
  ) throws {
    for (index, name) in names.enumerated() {
      let middle = try DropStage.middle(of: name, in: live)
      live.pointer(.pressed(point: middle, slop: 3, extending: index > 0))
      live.pointer(.released(point: middle))
    }
  }

  /// Deletes the selection, as the Edit menu does.
  static func delete(_ live: LiveDiagram) {
    live.delete()
  }

  @Test
  func `a delete is one step, the document loses the box and its arrow, and nothing is selected`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: false))
    let live = stage.live
    let arranged = DropStage.frames(in: live.scene)
    try Self.select(["a"], in: live)

    let shownBefore = live.diagram

    Self.delete(live)

    let inFile = try DiagramFile.decode(stage.saved())
    #expect(live.diagram == inFile)
    #expect(stage.undoManager.steps == 1)
    #expect(shownBefore != inFile)
    #expect(inFile.shapes.map(\.id.rawValue) == ["b", "c"])
    #expect(inFile.connectors.isEmpty)
    #expect(live.session.selection.isEmpty)
    var expected = arranged
    expected["a"] = nil
    #expect(DropStage.frames(in: live.scene) == expected)
    await stage.end()

    let reopened = try await DropStage.open(inFile)
    #expect(DropStage.frames(in: reopened.live.scene) == expected)
    await reopened.end()
  }

  @Test
  func `undo gives the bytes before the delete, redo the bytes after, and older steps still undo`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: false))
    let live = stage.live
    let original = try stage.saved()
    try Undo.drop("c", by: Point(x: 0, y: 60), in: live)
    let dropped = try stage.saved()
    try Self.select(["a"], in: live)
    Self.delete(live)
    let deleted = try stage.saved()
    #expect(live.words(for: .undo) == "Delete")

    Undo.undo(live)
    #expect(try stage.saved() == dropped)
    #expect(live.session.selection.isEmpty)
    #expect(live.words(for: .redo) == "Delete")
    Undo.redo(live)
    #expect(try stage.saved() == deleted)
    Undo.undo(live)
    Undo.undo(live)

    #expect(try stage.saved() == original)
    #expect(!live.canUndo)
    await stage.end()
  }

  @Test
  func `a box a new document no longer has is left out of the delete, and the rest are deleted`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try Self.select(["b", "c"], in: live)
    let withoutC = try live.diagram.applying([.remove(DropStage.identifier("c"))])
    try stage.reload(withoutC)
    #expect(try live.session.selection == [DropStage.identifier("b")])

    Self.delete(live)

    let inFile = try DiagramFile.decode(stage.saved())
    #expect(inFile.shapes.map(\.id.rawValue) == ["a"])
    #expect(live.diagram == inFile)
    Undo.undo(live)
    #expect(live.diagram == withoutC)
    await stage.end()
  }

  @Test
  func `delete can be chosen with a selection and nothing under way`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    #expect(!live.canDelete)
    try Self.select(["a"], in: live)
    #expect(live.canDelete)

    let middle = try DropStage.middle(of: "a", in: live)
    live.pointer(.pressed(point: middle, slop: 3, extending: false))
    #expect(!live.canDelete)
    live.delete()
    live.pointer(.released(point: middle))
    #expect(live.diagram.shapes.count == 3)
    #expect(live.canDelete)
    await stage.end()
  }

  @Test
  func `select all selects every box and arrow the window shows`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live

    live.selectAll()

    let names = live.session.selection.map(\.rawValue).sorted()
    #expect(names == ["a", "a--b", "b", "c"])
    let unselected = live.scene.shapes.filter { shape in
      !shape.isSelected
    }
    #expect(unselected.isEmpty)
    await stage.end()
  }
}
