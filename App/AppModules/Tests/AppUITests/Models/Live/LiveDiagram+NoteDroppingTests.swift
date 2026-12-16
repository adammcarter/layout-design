import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import AppUI

@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramNoteDroppingTests {
  @Test
  func `a dropped note is saved in one call with its place, moves no box, and keeps its place`(
  ) async throws {
    let inFile = try DropStage.noted()
    let stage = try await DropStage.open(inFile)
    let live = stage.live
    let arranged = DropStage.frames(in: live.scene)
    let card = try DropStage.card(of: "note-1", in: live)
    let travel = Point(x: 140, y: 60)

    let saved = try await stage.edits {
      live.pointer(.pressed(point: card.center, slop: 3, extending: false))
      let end = DropStage.moved(card.center, by: travel.x, travel.y)
      live.pointer(.moved(to: end))
      live.pointer(.released(point: end))
    }

    let only = try #require(saved.count == 1 ? saved.first : nil, "saved \(saved.count) times")
    let place = DropStage.moved(card.origin, by: travel.x, travel.y)
    let expected = try inFile.applying(
      ["a", "b", "c"].map { name in
        try DropStage.move(name, to: #require(arranged[name]).origin, byPerson: false)
      } + [DropStage.move("note-1", to: place, byPerson: true)],
    )
    #expect(only == expected)
    #expect(DropStage.frames(in: live.scene) == arranged)
    #expect(try DropStage.card(of: "note-1", in: live).origin == place)
    await stage.end()

    let reread = try stage.reread()
    #expect(reread.notes == expected.notes)
    #expect(reread.shapes == expected.shapes)
  }

  @Test
  func `a box and a note dropped together are saved in one call, holding the other boxes`(
  ) async throws {
    let inFile = try DropStage.noted()
    let stage = try await DropStage.open(inFile)
    let live = stage.live
    let arranged = DropStage.frames(in: live.scene)
    let card = try DropStage.card(of: "note-1", in: live)
    let start = try DropStage.middle(of: "a", in: live)
    for (point, extending) in [(start, false), (card.center, true)] {
      live.pointer(.pressed(point: point, slop: 3, extending: extending))
      live.pointer(.released(point: point))
    }
    let both: Set = try [DropStage.identifier("a"), DropStage.identifier("note-1")]
    try #require(live.session.selection == both)

    let saved = try await stage.edits {
      let end = DropStage.moved(start, by: -50, 80)
      live.pointer(.pressed(point: start, slop: 3, extending: false))
      live.pointer(.moved(to: end))
      live.pointer(.released(point: end))
    }

    let only = try #require(saved.count == 1 ? saved.first : nil, "saved \(saved.count) times")
    let expected = try inFile.applying([
      DropStage.move(
        "a",
        to: DropStage.moved(#require(arranged["a"]).origin, by: -50, 80),
        byPerson: true,
      ),
      DropStage.move("b", to: #require(arranged["b"]).origin, byPerson: false),
      DropStage.move("c", to: #require(arranged["c"]).origin, byPerson: false),
      DropStage.move("note-1", to: DropStage.moved(card.origin, by: -50, 80), byPerson: true),
    ])
    #expect(only == expected)
    await stage.end()
  }

  @Test(arguments: [false, true])
  func `a note dropped with no travel, or back where it started, saves nothing`(
    wentAway: Bool,
  ) async throws {
    let stage = try await DropStage.open(DropStage.noted())
    let live = stage.live

    let saved = try await stage.edits {
      let start = try DropStage.card(of: "note-1", in: live).center
      live.pointer(.pressed(point: start, slop: 3, extending: false))
      if wentAway {
        live.pointer(.moved(to: DropStage.moved(start, by: 50, 50)))
      }
      live.pointer(.released(point: start))
    }

    #expect(saved.isEmpty)
    #expect(!stage.undoManager.canUndo)
    #expect(try live.session.selection == [DropStage.identifier("note-1")])
    await stage.end()
  }
}
