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
struct LiveDiagramResizeTests {
  /// Selects the named box with a click on its middle, presses its handle at the edge and
  /// moves by the travel, without letting go; where the pointer ends.
  private static func resize(
    _ name: String,
    from edge: HandleEdge,
    by travel: Point,
    in live: LiveDiagram,
  ) throws -> Point {
    let middle = try DropStage.middle(of: name, in: live)
    live.pointer(.pressed(point: middle, slop: 3, extending: false))
    live.pointer(.released(point: middle))
    let handle = try #require(live.scene.handles.first { $0.edge == edge })
    live.pointer(.pressed(point: handle.point, slop: 3, extending: false))
    let end = DropStage.moved(handle.point, by: travel.x, travel.y)
    live.pointer(.moved(to: end))
    return end
  }

  /// The resize above, let go.
  private static func dropResize(
    _ name: String,
    from edge: HandleEdge,
    by travel: Point,
    in live: LiveDiagram,
  ) async throws {
    let end = try resize(name, from: edge, by: travel, in: live)
    live.pointer(.released(point: end))
  }

  @Test
  func `a drop saves in one call what the last preview showed, and reopening draws it so`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: false))
    let live = stage.live
    var preview: Rect?

    let saved = try await stage.edits {
      let end = try Self.resize("a", from: .left, by: Point(x: -30, y: 10), in: live)
      preview = DropStage.frames(in: live.scene)["a"]
      live.pointer(.released(point: end))
    }

    let frame = try #require(preview)
    #expect(saved.count == 1)
    #expect(frame.size == Size(width: 130, height: 40))
    #expect(DropStage.frames(in: live.scene)["a"] == frame)
    let reopened = try stage.reread()
    let drawn = DiagramScene(diagram: reopened, measurer: MockTextMeasurer())
    #expect(DropStage.frames(in: drawn)["a"] == frame)
    let shape = try #require(reopened.shapes.first { $0.id.rawValue == "a" })
    #expect(shape.size == frame.size)
    #expect(shape.position?.point == frame.origin)
    await stage.end()
  }

  @Test
  func `undo gives the bytes before the resize, redo the bytes after, named Resize`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let before = try stage.saved()
    try await Self.dropResize("a", from: .bottomRight, by: Point(x: 40, y: 20), in: live)
    let after = try stage.saved()
    #expect(after != before)
    #expect(live.history.undoName == .resize)
    #expect(live.words(for: .undo) == "Resize")

    LiveDiagramUndoTests.undo(live)
    #expect(try stage.saved() == before)
    #expect(live.words(for: .redo) == "Resize")

    LiveDiagramUndoTests.redo(live)
    #expect(try stage.saved() == after)
    await stage.end()
  }

  @Test
  func `a move after a resize undoes as Move first, then as Resize`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try await Self.dropResize("a", from: .right, by: Point(x: 40, y: 0), in: live)
    try LiveDiagramUndoTests.drop("b", by: Point(x: 0, y: 60), in: live)

    #expect(live.words(for: .undo) == "Move")
    LiveDiagramUndoTests.undo(live)
    #expect(live.words(for: .undo) == "Resize")
    await stage.end()
  }

  @Test
  func `a resize of a box a new document no longer has puts nothing back and records nothing`(
  ) async throws {
    let inFile = try DropStage.diagram(placed: true)
    let stage = try await DropStage.open(inFile)
    let live = stage.live
    let end = try Self.resize("a", from: .right, by: Point(x: 40, y: 0), in: live)
    let withoutA = try inFile.applying([.remove(DropStage.identifier("a"))])
    try stage.reload(withoutA)

    live.pointer(.released(point: end))

    #expect(try stage.reread() == withoutA)
    #expect(live.diagram == withoutA)
    #expect(live.history.undoNames == [.outsideChange])
    #expect(!live.session.isResizing)
    await stage.end()
  }

  @Test
  func `undo waits while a resize is held`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try LiveDiagramUndoTests.drop("b", by: Point(x: 0, y: 60), in: live)
    let moved = try stage.saved()
    _ = try Self.resize("a", from: .right, by: Point(x: 40, y: 0), in: live)

    live.undo()

    #expect(try stage.saved() == moved)
    #expect(live.canUndo)
    await stage.end()
  }
}
