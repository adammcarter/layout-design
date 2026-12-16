import AppKit
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import DiagramFiles
import Foundation
import Testing
@testable import AppUI

@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramPasteTests {
  private typealias Undo = LiveDiagramUndoTests

  /// Pastes, as the Edit menu does.
  static func paste(_ live: LiveDiagram) {
    live.paste()
  }

  /// The named items' ids.
  static func identifiers(_ names: [String]) throws -> Set<ItemIdentifier> {
    try Set(names.map { name in
      try DropStage.identifier(name)
    })
  }

  /// The named shape's saved place.
  static func place(
    of name: String,
    in diagram: Diagram,
  ) throws -> DiagramPosition? {
    try #require(diagram.shapes.first { $0.id.rawValue == name }).position
  }

  /// A place a person gave, at the point.
  static func byPerson(
    _ x: Double,
    _ y: Double,
  ) -> DiagramPosition {
    DiagramPosition(point: Point(x: x, y: y), isPlacedByPerson: true)
  }

  @Test
  func `copy then paste is one step, the copies 20 away and selected, named Paste`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try LiveDiagramDeleteTests.select(["a", "b"], in: live)
    live.copy()

    Self.paste(live)

    let inFile = try DiagramFile.decode(stage.saved())
    #expect(live.diagram == inFile)
    #expect(stage.undoManager.steps == 1)
    #expect(inFile.shapes.map(\.id.rawValue) == ["a", "b", "c", "box-a", "box-b"])
    #expect(inFile.connectors.map(\.id.rawValue) == ["a--b", "box-a--box-b"])
    #expect(try Self.place(of: "box-a", in: inFile) == Self.byPerson(20, 20))
    #expect(try Self.place(of: "box-b", in: inFile) == Self.byPerson(220, 20))
    #expect(try live.session.selection == Self.identifiers(["box-a", "box-b", "box-a--box-b"]))
    #expect(live.words(for: .undo) == "Paste")
    await stage.end()
  }

  @Test
  func `undo paste gives the bytes before, redo paste the bytes after, with the same ids`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: false))
    let live = stage.live
    let before = try stage.saved()
    try LiveDiagramDeleteTests.select(["a", "b"], in: live)
    live.copy()
    Self.paste(live)
    let after = try stage.saved()
    try #require(after != before)

    Undo.undo(live)
    #expect(try stage.saved() == before)
    #expect(live.words(for: .redo) == "Paste")
    Undo.redo(live)

    #expect(try stage.saved() == after)
    #expect(live.words(for: .undo) == "Paste")
    await stage.end()
  }

  @Test
  func `each paste of the same copy lands 20 further on, and a new copy starts again at 20`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try LiveDiagramDeleteTests.select(["a", "b"], in: live)
    live.copy()

    Self.paste(live)
    Self.paste(live)
    Self.paste(live)
    try #require(live.session.selection.contains(DropStage.identifier("box-a-3")))
    live.copy()
    Self.paste(live)

    let inFile = try DiagramFile.decode(stage.saved())
    #expect(try Self.place(of: "box-a", in: inFile) == Self.byPerson(20, 20))
    #expect(try Self.place(of: "box-a-2", in: inFile) == Self.byPerson(40, 40))
    #expect(try Self.place(of: "box-a-3", in: inFile) == Self.byPerson(60, 60))
    #expect(try Self.place(of: "box-a-4", in: inFile) == Self.byPerson(80, 80))
    #expect(try Self.place(of: "box-b-4", in: inFile) == Self.byPerson(280, 80))
    await stage.end()
  }

  @Test
  func `on a diagram never dragged a paste moves nothing already there`() async throws {
    let stage = try await DropStage.open(DropStage.noted())
    let live = stage.live
    let shapes = DropStage.frames(in: live.scene)
    let card = try DropStage.card(of: "note-1", in: live)
    try LiveDiagramDeleteTests.select(["a"], in: live)
    live.copy()

    Self.paste(live)

    let after = DropStage.frames(in: live.scene)
    for (name, frame) in shapes {
      #expect(after[name] == frame, "\(name)")
    }
    #expect(try DropStage.card(of: "note-1", in: live) == card)
    let original = try #require(shapes["a"])
    #expect(
      after["box-a"]?.origin == Point(x: original.origin.x + 20, y: original.origin.y + 20),
    )
    #expect(live.diagram.notes.count == 2)
    await stage.end()
  }
}
