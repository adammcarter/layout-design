import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Foundation
import Testing
@testable import AppUI

@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramFailedDropTests {
  @Test
  func `a drop the diagram's rules refuse puts the boxes back`() async throws {
    let inFile = try DropStage.diagram(placed: true)
    let stage = try await DropStage.open(inFile)
    let live = stage.live
    let before = live.scene
    let far = Point(x: .greatestFiniteMagnitude, y: 0)

    let end = try DropStage.drag("a", by: far, in: live)
    live.pointer(.moved(to: DropStage.moved(end, by: far.x, 0)))
    live.pointer(.released(point: DropStage.moved(end, by: far.x, 0)))

    #expect(try stage.reread() == inFile)
    #expect(live.diagram == inFile)
    #expect(try live.scene == before.selecting([DropStage.identifier("a")]))
    #expect(!live.session.isAwaitingSave)
    #expect(!stage.undoManager.canUndo)
    await stage.end()
  }

  @Test
  func `a window with no document selects and previews, and puts the boxes back at the drop`(
  ) throws {
    let inFile = try DropStage.diagram(placed: true)
    let live = LiveDiagram(diagram: inFile, measurer: MockTextMeasurer())
    let before = live.scene

    let end = try DropStage.drag("a", by: Point(x: 60, y: 0), in: live)
    let preview = live.scene
    live.pointer(.released(point: end))

    #expect(DropStage.frames(in: preview)["a"]?.origin == Point(x: 60, y: 0))
    #expect(live.diagram == inFile)
    #expect(try live.scene == before.selecting([DropStage.identifier("a")]))
    #expect(!live.session.isAwaitingSave)
  }
}
