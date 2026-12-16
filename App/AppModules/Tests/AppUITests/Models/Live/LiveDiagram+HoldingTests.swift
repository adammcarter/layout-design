import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import AppUI

@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramHoldingTests {
  /// The arranged boxes with `note-1` on `a`, `note-2` on `c`, `note-3` on `a--b` and
  /// `note-4` on nothing, none with a place.
  private static func notes() throws -> Diagram {
    try DropStage.noted().applying(
      [("note-2", "c"), ("note-3", "a--b"), ("note-4", nil)].map { name, item in
        try .addNote(
          DiagramNote(
            id: DropStage.identifier(name),
            text: "Held \(name)",
            pinnedTo: item.map(DropStage.identifier),
            position: nil,
          ),
        )
      },
    )
  }

  /// Every shape's frame and every note's card in the scene, by name.
  private static func places(in scene: DiagramScene) -> [String: Rect] {
    var places = DropStage.frames(in: scene)
    for note in scene.notes {
      places[note.id.rawValue] = note.frame
    }
    return places
  }

  /// What is dragged: the items selected first, if any, and the one pressed.
  struct Drop: CustomTestStringConvertible {
    let selected: [String]
    let pressed: String

    var testDescription: String {
      "\(pressed)\(selected.isEmpty ? "" : " with \(selected.joined(separator: " and "))")"
    }
  }

  @Test(
    arguments: [
      Drop(selected: [], pressed: "b"),
      Drop(selected: [], pressed: "note-2"),
      Drop(selected: ["c", "note-1"], pressed: "c"),
    ],
  )
  func `after any drop the file holds every place, and reopened it draws the last preview`(
    drop: Drop,
  ) async throws {
    let stage = try await DropStage.open(Self.notes())
    let live = stage.live
    let spot = { (name: String) throws -> Point in
      try #require(Self.places(in: live.scene)[name]).center
    }
    for (index, name) in drop.selected.enumerated() {
      let point = try spot(name)
      live.pointer(.pressed(point: point, slop: 3, extending: index > 0))
      live.pointer(.released(point: point))
    }
    let start = try spot(drop.pressed)
    let end = DropStage.moved(start, by: 70, 55)
    var preview: [String: Rect] = [:]

    let saved = try await stage.edits {
      live.pointer(.pressed(point: start, slop: 3, extending: false))
      live.pointer(.moved(to: end))
      preview = Self.places(in: live.scene)
      live.pointer(.released(point: end))
    }

    #expect(saved.count == 1)
    await stage.end()
    let reread = try stage.reread()
    #expect(reread.shapes.allSatisfy { $0.position != nil })
    #expect(reread.notes.allSatisfy { $0.position != nil })
    let reopened = DiagramScene(diagram: reread, measurer: MockTextMeasurer())
    #expect(Self.places(in: reopened) == preview)
  }
}
