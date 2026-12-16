import AppKit
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import DiagramFiles
import Testing
@testable import AppUI

/// A reload tells the system document nothing: no change-count update and no undo step. What
/// the person then does, undo and redo included, is counted as their edit, and the undo
/// manager's top steps always agree with the window's history.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramReloadChangeCountTests {
  @Test(arguments: [0, 1, 3], [false, true])
  func `a reload updates no change count and registers no undo step`(
    commits: Int,
    changesDiagram: Bool,
  ) async throws {
    var window = try await CountingWindow.open(commits: commits)
    let named = window.stage.undoManager.named
    await window.settle()
    window.document.reverted()

    if changesDiagram {
      try await window.reload()
    } else {
      try window.stage.reload(window.stage.live.diagram)
    }
    await window.settle()

    #expect(window.document.updates.isEmpty)
    #expect(!window.document.isDocumentEdited)
    #expect(window.stage.undoManager.named == named)
    #expect(!window.stage.undoManager.canUndo)
    #expect(!window.stage.undoManager.canRedo)
    #expect(window.stage.live.history.undoNames.count == commits + (changesDiagram ? 1 : 0))
    await window.stage.end()
  }

  @Test(arguments: [0, 1, 3])
  func `undo after a reload takes the outside change back as the person's edit, redo brings it`(
    commits: Int,
  ) async throws {
    var window = try await CountingWindow.open(commits: commits)
    let before = window.stage.live.diagram
    try await window.reload()
    let live = window.stage.live

    live.undo()
    await window.settle()

    #expect(live.diagram == before)
    #expect(live.document?.diagram == before)
    #expect(window.document.isDocumentEdited)
    #expect(window.document.updates == ["done"])
    #expect(live.words(for: .redo) == "Outside Change")
    live.redo()
    await window.settle()
    #expect(live.diagram == window.inFile)
    #expect(live.document?.diagram == window.inFile)
    #expect(!window.document.isDocumentEdited)
    await window.stage.end()
  }

  @Test
  func `undo after a reload goes on into the person's older steps, in order, named`(
  ) async throws {
    var window = try await CountingWindow.open()
    let live = window.stage.live
    try LiveDiagramDocumentTests.delete(["c"], in: live)
    let deleted = live.diagram
    try window.edit()
    let moved = live.diagram
    let opened = try DropStage.diagram(placed: true)
    try await window.reload()

    var seen: [(String?, Diagram)] = []
    for _ in 0 ..< 3 {
      let title = live.words(for: .undo)
      live.undo()
      seen.append((title, live.diagram))
    }
    await window.settle()

    #expect(seen.map(\.0) == ["Outside Change", "Move", "Delete"])
    #expect(seen.map(\.1) == [moved, deleted, opened])
    #expect(!live.canUndo)
    #expect(window.document.isDocumentEdited)
    for expected in [deleted, moved, window.inFile] {
      live.redo()
      #expect(live.diagram == expected)
    }
    await window.settle()
    #expect(!live.canRedo)
    #expect(!window.document.isDocumentEdited)
    await window.stage.end()
  }

  @Test
  func `on an undo manager that groups by event, the person's undo and redo count as undone`(
  ) async throws {
    let inFile = try DropStage.diagram(placed: true)
    let manager = UndoManager()
    let document = ChangeCountingDocument(undoManager: manager)
    let live = LiveDiagram(diagram: inFile, measurer: MockTextMeasurer())
    live.load(DiagramDocument(diagram: inFile), undoManager: manager, isEditable: true)
    try LiveDiagramDocumentTests.delete(["c"], in: live)
    let deleted = live.diagram

    let settler = CountSettler()

    live.undo()
    await settler.settle()
    let afterUndo = document.updates
    let editedAfterUndo = document.isDocumentEdited
    live.redo()
    await settler.settle()

    #expect(afterUndo == ["done", "undone"])
    #expect(!editedAfterUndo)
    #expect(document.updates == ["done", "undone", "redone"])
    #expect(document.isDocumentEdited)
    #expect(live.diagram == deleted)
  }

  @Test(arguments: [0, 2])
  func `a person's edit after a reload registers exactly one undo step, named`(
    commits: Int,
  ) async throws {
    var window = try await CountingWindow.open(commits: commits)
    await window.settle()
    try await window.reload()
    let named = window.stage.undoManager.named

    try LiveDiagramDocumentTests.delete(["c"], in: window.stage.live)
    await window.settle()

    #expect(Array(window.stage.undoManager.named.dropFirst(named.count)) == ["Delete"])
    #expect(window.stage.undoManager.undoActionName == "Delete")
    #expect(window.document.updates == ["done"])
    #expect(window.document.isDocumentEdited)
    await window.stage.end()
  }

  @Test(arguments: [
    [CountingWindow.Action.edit, .reload, .undo, .undo, .edit, .reload, .redo],
    [.reload, .undo, .redo, .undo, .undo, .redo, .redo],
    [.edit, .edit, .undo, .reload, .undo, .redo, .undo, .edit, .undo, .redo],
    [.edit, .undo, .redo, .reload, .reload, .undo, .undo, .redo, .edit, .undo],
    [.reload, .edit, .save, .undo, .undo],
    [.edit, .save, .undo, .redo],
    [.reload, .undo, .save, .redo],
    [.edit, .save, .undo, .edit, .undo, .redo],
    [.reload, .undo, .save, .undo, .redo, .redo],
  ])
  func `the undo manager's tops match the history, and edited means unlike the file`(
    actions: [CountingWindow.Action],
  ) async throws {
    var window = try await CountingWindow.open()

    for (index, action) in actions.enumerated() {
      try await window.perform(action)
      await window.settle()
      let done = actions.prefix(index + 1).map(\.description).joined(separator: ", ")
      #expect(window.isMatched, "after \(done)")
      #expect(
        window.document.isDocumentEdited == (window.stage.live.diagram != window.inFile),
        "after \(done)",
      )
    }
    await window.stage.end()
  }

  @Test
  func `a reload takes off a forward step the window left, so the menu's Undo counts no no-op`(
  ) async throws {
    var window = try await CountingWindow.open(commits: 1)
    try await window.reload()
    let live = window.stage.live
    live.undo()
    try #require(
      window.stage.undoManager.undoActionUserInfoValue(forKey: LiveDiagram.stepsBackKey)
        as? Bool == false,
    )
    await window.settle()
    window.document.reverted()
    let inFile = try live.diagram.applying([.setTitle("Saved again")])
    window.inFile = inFile

    try live.load(
      DiagramDocument(data: DiagramFile.encode(inFile)),
      undoManager: window.stage.undoManager,
      isEditable: true,
    )
    let leftToUndo = window.stage.undoManager.canUndo
    if leftToUndo {
      window.stage.undoManager.undo()
    }
    await window.settle()

    #expect(!leftToUndo)
    #expect(!window.stage.undoManager.canRedo)
    #expect(live.diagram == inFile)
    #expect(window.document.updates.isEmpty)
    #expect(!window.document.isDocumentEdited)
    await window.stage.end()
  }
}
