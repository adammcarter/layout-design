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
struct LiveDiagramCutTests {
  private typealias Undo = LiveDiagramUndoTests
  private typealias Paste = LiveDiagramPasteTests

  /// Cuts, as the Edit menu does.
  static func cut(_ live: LiveDiagram) {
    live.cut()
  }

  @Test
  func `a cut puts the selection on the pasteboard and deletes it in one step, named Cut`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: false))
    let live = stage.live
    let before = try stage.saved()
    try LiveDiagramDeleteTests.select(["a", "b"], in: live)
    let copied = try #require(live.session.copying(on: live.scene, of: live.diagram))

    Self.cut(live)

    let inFile = try DiagramFile.decode(stage.saved())
    #expect(stage.undoManager.steps == 1)
    #expect(inFile.shapes.map(\.id.rawValue) == ["c"])
    #expect(inFile.connectors.isEmpty)
    #expect(live.session.selection.isEmpty)
    #expect(live.clipboard.read() == copied)
    #expect(live.words(for: .undo) == "Cut")
    let after = try stage.saved()

    Undo.undo(live)
    #expect(try stage.saved() == before)
    #expect(live.clipboard.read() == copied)
    #expect(live.words(for: .redo) == "Cut")
    Undo.redo(live)
    #expect(try stage.saved() == after)
    await stage.end()
  }

  @Test
  func `a figure cut, undone, redone and pasted comes back whole each time`() async throws {
    let figure = try DiagramFigure(
      id: DropStage.identifier("f"),
      title: "",
      notation: FigureNotation(validating: "mermaid"),
      source: "graph TD; a --> b",
      position: DiagramPosition(point: Point(x: 600, y: 300), isPlacedByPerson: true),
      size: Size(width: 200, height: 120),
    )
    let stage = try await DropStage.open(
      DropStage.diagram(placed: true).applying([.addFigure(figure)]),
    )
    let live = stage.live
    let before = try stage.saved()
    let middle = Point(x: 700, y: 360)
    live.pointer(.pressed(point: middle, slop: 3, extending: false))
    live.pointer(.released(point: middle))
    try #require(live.session.selection == [figure.id])

    Self.cut(live)

    #expect(try DiagramFile.decode(stage.saved()).figures.isEmpty)
    #expect(live.clipboard.read()?.diagram.figures == [figure])
    let after = try stage.saved()
    Undo.undo(live)
    #expect(try stage.saved() == before)
    Undo.redo(live)
    #expect(try stage.saved() == after)
    Paste.paste(live)
    var pasted = figure
    pasted.id = try DropStage.identifier("mermaid-1")
    pasted.position = DiagramPosition(point: Point(x: 620, y: 320), isPlacedByPerson: true)
    #expect(try DiagramFile.decode(stage.saved()).figures == [pasted])
    #expect(live.session.selection == [pasted.id])
    await stage.end()
  }

  @Test
  func `a cut then a paste gives the items back 20 away, with ids from their titles`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: false))
    let live = stage.live
    let drawn = DropStage.frames(in: live.scene)
    try LiveDiagramDeleteTests.select(["a", "b"], in: live)

    Self.cut(live)
    Paste.paste(live)

    let inFile = try DiagramFile.decode(stage.saved())
    #expect(inFile.shapes.map(\.id.rawValue) == ["c", "box-a", "box-b"])
    #expect(inFile.connectors.map(\.id.rawValue) == ["box-a--box-b"])
    let origin = try #require(drawn["a"]).origin
    #expect(
      try Paste.place(of: "box-a", in: inFile) == Paste.byPerson(origin.x + 20, origin.y + 20),
    )
    #expect(DropStage.frames(in: live.scene)["c"] == drawn["c"])
    #expect(live.words(for: .undo) == "Paste")
    await stage.end()
  }

  @Test
  func `a cut of an arrow alone deletes it and leaves the pasteboard as it was`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    stage.pasteboard.clearContents()
    stage.pasteboard.setString("theirs", forType: .string)
    let change = stage.pasteboard.changeCount
    let onLine = Point(x: 150, y: 20)
    live.pointer(.pressed(point: onLine, slop: 3, extending: false))
    live.pointer(.released(point: onLine))
    try #require(try live.session.selection == [DropStage.identifier("a--b")])

    Self.cut(live)

    #expect(live.diagram.connectors.isEmpty)
    #expect(live.diagram.shapes.count == 3)
    #expect(live.words(for: .undo) == "Cut")
    #expect(stage.pasteboard.changeCount == change)
    #expect(stage.pasteboard.string(forType: .string) == "theirs")
    await stage.end()
  }
}
