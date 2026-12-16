import CoreDiagram
import CoreGeometry
import Testing
@testable import AppUI

/// A window's Recent Changes take each change from outside it hands its canvas, and nothing of
/// the person's own.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramRecentChangesTests {
  @Test
  func `a reload with another diagram adds its lines to Recent Changes`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let changed = try stage.live.diagram.applying([
      .addShape(ChangeDiagrams.box("refunds", title: "Refunds", at: Point(x: 0, y: 200))),
    ])

    try stage.reload(changed)

    #expect(stage.live.recentChanges.lines.map(\.words) == ["Added Refunds"])
    await stage.end()
  }

  @Test
  func `the person's own edit adds nothing`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))

    try LiveDiagramDocumentTests.delete(["c"], in: stage.live)

    #expect(stage.live.recentChanges.lines.isEmpty)
    await stage.end()
  }
}
