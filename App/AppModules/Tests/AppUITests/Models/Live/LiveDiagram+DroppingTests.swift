import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import AppUI

@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramDroppingTests {
  @Test
  func `a drop is committed in one step holding every move, and nothing else moves`() async throws {
    let inFile = try DropStage.diagram(placed: false)
    let stage = try await DropStage.open(inFile)
    let live = stage.live
    let arranged = DropStage.frames(in: live.scene)

    let saved = try await stage.edits {
      let end = try DropStage.drag("a", by: Point(x: 30, y: 12), in: live)
      live.pointer(.released(point: end))
    }

    let only = try #require(saved.count == 1 ? saved.first : nil, "saved \(saved.count) times")
    let pressed = try #require(arranged["a"]).origin
    let expected = try inFile.applying([
      DropStage.move("a", to: DropStage.moved(pressed, by: 30, 12), byPerson: true),
      DropStage.move("b", to: #require(arranged["b"]).origin, byPerson: false),
      DropStage.move("c", to: #require(arranged["c"]).origin, byPerson: false),
    ])
    #expect(only == expected)
    #expect(live.diagram.shapes == expected.shapes)
    await stage.end()
  }

  @Test(arguments: [false, true])
  func `a drop with no travel, or back where it started, commits nothing`(
    wentAway: Bool,
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live

    let saved = try await stage.edits {
      let start = try DropStage.middle(of: "a", in: live)
      live.pointer(.pressed(point: start, slop: 3, extending: false))
      if wentAway {
        live.pointer(.moved(to: DropStage.moved(start, by: 50, 50)))
      }
      live.pointer(.released(point: start))
    }

    #expect(saved.isEmpty)
    #expect(!stage.undoManager.canUndo)
    await stage.end()
  }

  @Test
  func `the scene after a drop is the last preview`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: false))
    let live = stage.live
    // Far past everything on both axes, so `b` clicks into line with nothing and the
    // preview shows no guide.
    let end = try DropStage.drag("b", by: Point(x: -1500, y: 1500), in: live)
    let preview = live.scene

    live.pointer(.released(point: end))
    let dropped = live.scene

    #expect(dropped == preview)
    #expect(live.scene == preview)
    #expect(!live.session.isAwaitingSave)
    #expect(try stage.reread() == live.diagram)
    await stage.end()
  }
}
