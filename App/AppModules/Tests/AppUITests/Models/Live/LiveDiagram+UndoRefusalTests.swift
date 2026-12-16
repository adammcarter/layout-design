import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Foundation
import Testing
@testable import AppUI

@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramUndoRefusalTests {
  private typealias Undo = LiveDiagramUndoTests

  @Test
  func `a drop the rules refuse records nothing`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try Undo.drop("a", by: Point(x: 30, y: 0), in: live)
    let recorded = live.history

    let far = Point(x: .greatestFiniteMagnitude, y: 0)
    let end = try DropStage.drag("b", by: far, in: live)
    live.pointer(.moved(to: DropStage.moved(end, by: far.x, 0)))
    live.pointer(.released(point: DropStage.moved(end, by: far.x, 0)))

    #expect(live.history == recorded)
    #expect(!live.canRedo)
    await stage.end()
  }

  @Test
  func `undo does nothing during a drag, and works once it is dropped`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try Undo.drop("a", by: Point(x: 30, y: 0), in: live)
    let first = try stage.saved()
    try Undo.drop("b", by: Point(x: 0, y: 50), in: live)
    let second = try stage.saved()
    let start = try DropStage.middle(of: "c", in: live)
    live.pointer(.pressed(point: start, slop: 3, extending: false))

    live.undo()
    #expect(try stage.saved() == second)
    live.pointer(.released(point: start))
    Undo.undo(live)

    #expect(try stage.saved() == first)
    #expect(live.canRedo)
    await stage.end()
  }
}
