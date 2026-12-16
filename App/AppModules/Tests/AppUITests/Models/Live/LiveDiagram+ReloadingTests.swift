import CoreBehaviour
import CoreDiagram
import CoreGeometry
import DiagramFiles
import Foundation
import Testing
@testable import AppUI

/// The same window handed a new document object with the same undo manager, as the system does
/// when another app saves the file, on Revert and on Restore: the window keeps its undo list, a
/// different diagram is one more step named Outside Change, and the window's undo and redo take
/// the steps from its history, with none put back on the undo manager the system emptied.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramReloadingTests {
  private typealias Undo = LiveDiagramUndoTests

  /// The diagram as another app saved it: a new title and the arrow from `a` to `b` gone.
  private static func outside(_ shown: Diagram) throws -> Diagram {
    try shown.applying([.setTitle("Saved elsewhere"), .remove(DropStage.identifier("a--b"))])
  }

  /// A window on the placed boxes where the person deleted `c` and then moved `a`: the
  /// diagrams before and after each step.
  private static func edited() async throws -> (stage: DropStage, diagrams: [Diagram]) {
    let inFile = try DropStage.diagram(placed: true)
    let stage = try await DropStage.open(inFile)
    try LiveDiagramDocumentTests.delete(["c"], in: stage.live)
    let deleted = stage.live.diagram
    try Undo.drop("a", by: Point(x: 30, y: 60), in: stage.live)
    return (stage, [inFile, deleted, stage.live.diagram])
  }

  /// How many steps the window takes back, one at a time as the Edit menu does, until it has
  /// none; at most twice the history's limit.
  private static func undoAll(_ live: LiveDiagram) -> Int {
    var undone = 0
    while live.canUndo, undone < 2 * LiveDiagram.levelsOfUndo {
      live.undo()
      undone += 1
    }
    return undone
  }

  @Test
  func `a reload with another diagram keeps the person's steps and adds one outside change`(
  ) async throws {
    let (stage, diagrams) = try await Self.edited()
    let live = stage.live
    let first = try #require(live.document)
    let changed = try Self.outside(diagrams[2])

    try stage.reload(changed)

    let second = try #require(live.document)
    #expect(second !== first)
    #expect(live.diagram == changed)
    #expect(second.diagram == changed)
    #expect(live.history.undoNames == [.delete, .move, .outsideChange])
    #expect(!stage.undoManager.canUndo)
    #expect(live.words(for: .undo) == "Outside Change")
    #expect(!stage.undoManager.canRedo)
    await stage.end()
  }

  @Test
  func `undo walks the outside change and then the person's steps, and redo walks forward`(
  ) async throws {
    let (stage, diagrams) = try await Self.edited()
    let live = stage.live
    let changed = try Self.outside(diagrams[2])
    try stage.reload(changed)
    let document = try #require(live.document)

    for expected in diagrams.reversed() {
      Undo.undo(live)
      #expect(live.diagram == expected)
      #expect(document.diagram == expected)
    }
    #expect(!live.canUndo)
    for expected in diagrams.dropFirst() + [changed] {
      Undo.redo(live)
      #expect(live.diagram == expected)
      #expect(document.diagram == expected)
    }

    #expect(!live.canRedo)
    #expect(live.words(for: .undo) == "Outside Change")
    await stage.end()
  }

  @Test
  func `undoing an outside change hands the diagram before it to the document`() async throws {
    let (stage, diagrams) = try await Self.edited()
    try stage.reload(Self.outside(diagrams[2]))

    Undo.undo(stage.live)

    #expect(try stage.saved() == DiagramFile.encode(diagrams[2]))
    #expect(stage.live.words(for: .redo) == "Outside Change")
    #expect(stage.live.words(for: .undo) == "Move")
    await stage.end()
  }

  @Test
  func `a reload with the same diagram keeps the list, adds nothing and leaves nothing to redo`(
  ) async throws {
    let (stage, diagrams) = try await Self.edited()
    let live = stage.live
    let first = try #require(live.document)
    Undo.undo(live)
    try #require(live.canRedo)

    try stage.reload(diagrams[1])

    let second = try #require(live.document)
    #expect(second !== first)
    #expect(second.diagram == diagrams[1])
    #expect(live.diagram == diagrams[1])
    #expect(live.history.undoNames == [.delete])
    #expect(!live.canRedo)
    #expect(!stage.undoManager.canRedo)
    #expect(!stage.undoManager.canUndo)
    #expect(live.words(for: .undo) == "Delete")
    #expect(Self.undoAll(live) == 1)
    #expect(live.diagram == diagrams[0])
    #expect(second.diagram == diagrams[0])
    #expect(first.diagram == diagrams[1])
    await stage.end()
  }

  @Test
  func `a second outside change keeps the list and drops the redo of the first`() async throws {
    let (stage, diagrams) = try await Self.edited()
    let live = stage.live
    try stage.reload(Self.outside(diagrams[2]))
    Undo.undo(live)
    try #require(live.history.redoName == .outsideChange)
    let again = try diagrams[2].applying([.setTitle("Saved again")])

    try stage.reload(again)

    #expect(live.diagram == again)
    #expect(live.history.undoNames == [.delete, .move, .outsideChange])
    #expect(!live.canRedo)
    #expect(!stage.undoManager.canRedo)
    Undo.undo(live)
    #expect(live.diagram == diagrams[2])
    #expect(Self.undoAll(live) == 2)
    #expect(live.diagram == diagrams[0])
    await stage.end()
  }

  @Test
  func `on an undo manager that groups by event, undo after a reload takes each step on its own`(
  ) throws {
    let inFile = try DropStage.diagram(placed: true)
    let manager = UndoManager()
    let live = LiveDiagram(diagram: inFile, measurer: MockTextMeasurer())
    live.load(DiagramDocument(diagram: inFile), undoManager: manager, isEditable: true)
    try LiveDiagramDocumentTests.delete(["c"], in: live)
    let deleted = live.diagram
    try LiveDiagramDocumentTests.delete(["b"], in: live)
    let both = live.diagram
    let changed = try both.applying([.setTitle("Saved elsewhere")])
    manager.removeAllActions()

    live.load(DiagramDocument(diagram: changed), undoManager: manager, isEditable: true)

    #expect(manager.groupsByEvent)
    #expect(manager.groupingLevel == 0)
    #expect(!manager.canUndo)
    live.undo()
    #expect(live.diagram == both)
    live.undo()
    #expect(live.diagram == deleted)
    live.undo()
    #expect(live.diagram == inFile)
    #expect(!live.canUndo)
  }

  @Test
  func `a reload the system did not empty first takes the window's steps off it`(
  ) async throws {
    let (stage, diagrams) = try await Self.edited()
    let reloaded = try DiagramDocument(data: DiagramFile.encode(Self.outside(diagrams[2])))

    stage.live.load(reloaded, undoManager: stage.undoManager, isEditable: true)

    #expect(!stage.undoManager.canUndo)
    #expect(Self.undoAll(stage.live) == 3)
    #expect(stage.live.diagram == diagrams[0])
    await stage.end()
  }

  @Test
  func `the limit of steps holds across a reload`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let boxA = try DropStage.identifier("a")
    var firstMove: Diagram?
    for step in 1 ... 100 {
      live.commit(
        [.move(
          boxA,
          to: DiagramPosition(point: Point(x: Double(step), y: 0), isPlacedByPerson: true),
        )],
        as: .move,
      )
      if step == 1 {
        firstMove = live.diagram
      }
    }

    try stage.reload(Self.outside(live.diagram))

    #expect(live.history.undoNames.count == 100)
    #expect(Self.undoAll(live) == 100)
    #expect(!live.canUndo)
    #expect(live.diagram == firstMove)
    await stage.end()
  }

  @Test
  func `a reload during a drag keeps the list and the drag, and the drop is one more step`(
  ) async throws {
    let inFile = try DropStage.diagram(placed: true)
    let stage = try await DropStage.open(inFile)
    let live = stage.live
    try LiveDiagramDocumentTests.delete(["c"], in: live)
    let end = try DropStage.drag("a", by: Point(x: 40, y: 30), in: live)
    try #require(live.isBusy)

    try stage.reload(live.diagram.applying([.setTitle("Saved elsewhere")]))

    #expect(live.isBusy)
    #expect(live.history.undoNames == [.delete, .outsideChange])
    live.pointer(.released(point: end))
    #expect(live.history.undoNames == [.delete, .outsideChange, .move])
    #expect(Self.undoAll(live) == 3)
    #expect(live.diagram == inFile)
    await stage.end()
  }

  @Test
  func `the first load starts afresh and registers nothing`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))

    #expect(stage.live.history == CanvasHistory())
    #expect(stage.undoManager.named.isEmpty)
    await stage.end()
  }
}
