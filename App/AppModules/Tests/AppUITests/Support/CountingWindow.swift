import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import AppUI

/// A window on the placed boxes, its system document counting changes, and the diagram the
/// file holds: the one last loaded or saved.
@MainActor
struct CountingWindow {
  /// One thing done to the window.
  enum Action: CustomStringConvertible {
    case edit
    case reload
    case undo
    case redo
    case save

    var description: String {
      switch self {
      case .edit: "edit"
      case .reload: "reload"
      case .undo: "undo"
      case .redo: "redo"
      case .save: "save"
      }
    }
  }

  let stage: DropStage
  let document: ChangeCountingDocument
  let settler = CountSettler()
  var inFile: Diagram
  var reloads = 0
  var edits = 0

  /// The agent writes the file with a new title, and the system reads it again.
  mutating func reload() async throws {
    await settle()
    reloads += 1
    inFile = try stage.live.diagram.applying([.setTitle("Saved elsewhere \(reloads)")])
    document.reverted()
    try stage.reload(inFile)
  }

  /// The person moves box `a` one step along.
  mutating func edit() throws {
    edits += 1
    let position = DiagramPosition(
      point: Point(x: Double(edits) * 5, y: 0),
      isPlacedByPerson: true,
    )
    try stage.live.commit([.move(DropStage.identifier("a"), to: position)], as: .move)
  }

  /// Waits until the system has counted every step so far (`CountSettler`).
  func settle() async {
    await settler.settle()
  }

  /// The system autosaves what the window shows: the file holds it, and nothing is unsaved.
  mutating func save() async {
    await settle()
    inFile = stage.live.diagram
    document.updateChangeCount(.changeCleared)
  }

  mutating func perform(_ action: Action) async throws {
    switch action {
    case .edit:
      try edit()
    case .reload:
      try await reload()
    case .undo:
      stage.live.undo()
    case .redo:
      stage.live.redo()
    case .save:
      await save()
    }
  }

  /// A window on the placed boxes, with as many of the person's moves as asked.
  static func open(commits: Int = 0) async throws -> CountingWindow {
    let inFile = try DropStage.diagram(placed: true)
    let stage = try await DropStage.open(inFile)
    var window = CountingWindow(
      stage: stage,
      document: ChangeCountingDocument(undoManager: stage.undoManager),
      inFile: inFile,
    )
    for _ in 0 ..< commits {
      try window.edit()
    }
    return window
  }

  /// Whether the top step on one side of the undo manager, if any, is one of the window's and
  /// steps the history the way it says, named for the history's step that way.
  private static func agrees(
    name: String?,
    stepsBack: Bool?,
    with history: CanvasHistory,
  ) -> Bool {
    guard let name else {
      return true
    }
    guard let stepsBack, let step = stepsBack ? history.undoName : history.redoName else {
      return false
    }

    return LiveDiagram.words(for: step) == name
  }

  /// Whether both of the undo manager's top steps agree with the window's history.
  var isMatched: Bool {
    let manager = stage.undoManager
    let key = LiveDiagram.stepsBackKey
    let history = stage.live.history
    return Self.agrees(
      name: manager.canUndo ? manager.undoActionName : nil,
      stepsBack: manager.undoActionUserInfoValue(forKey: key) as? Bool,
      with: history,
    ) && Self.agrees(
      name: manager.canRedo ? manager.redoActionName : nil,
      stepsBack: manager.redoActionUserInfoValue(forKey: key) as? Bool,
      with: history,
    )
  }
}
