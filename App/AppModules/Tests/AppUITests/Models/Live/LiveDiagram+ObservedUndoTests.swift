import AppKit
import CoreDiagram
import DiagramFiles
import Observation
import Testing
@testable import AppUI

/// What a view reads to show Undo and Redo follows the window as SwiftUI observes it, from
/// before the window has loaded its document: loading it, a change from outside, an undo, and
/// the system taking leave to change the document away and giving it back each tell whatever
/// read Undo or Redo, which then reads the new state.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramObservedUndoTests {
  /// Where a view reads whether Undo or Redo can be chosen.
  enum Reading: CaseIterable, Sendable {
    /// The window's own `canUndo` and `canRedo`.
    case model

    /// The toolbar's Undo and Redo buttons (`ToolbarAction.isEnabled(in:)`).
    case toolbar

    /// The canvas's Edit menu (`LiveDiagram.canPerform(_:)`).
    case canvas

    /// Whether Undo, or else Redo, can be chosen in the window, as read here.
    @MainActor
    func isEnabled(
      in live: LiveDiagram,
      undo isUndo: Bool,
    ) -> Bool {
      switch self {
      case .model:
        isUndo ? live.canUndo : live.canRedo
      case .toolbar:
        (isUndo ? ToolbarAction.undo : ToolbarAction.redo).isEnabled(in: live)
      case .canvas:
        live.canPerform(isUndo ? .undo : .redo)
      }
    }
  }

  /// A window that has not loaded its document yet, as SwiftUI first draws it, with the
  /// document it will load.
  private static func unloaded() throws -> (stage: DropStage, document: DiagramDocument) {
    let document = try DiagramDocument(data: DiagramFile.encode(DropStage.diagram(placed: true)))
    let undoManager = StepUndoManager()
    let pasteboard = NSPasteboard.withUniqueName()
    let live = LiveDiagram(
      diagram: document.diagram,
      measurer: MockTextMeasurer(),
      pasteboard: pasteboard,
    )
    undoManager.live = live
    let stage = DropStage(
      live: live,
      undoManager: undoManager,
      pasteboard: pasteboard,
      ownsPasteboard: true,
    )
    return (stage, document)
  }

  /// The diagram as an agent wrote it: a new title.
  private static func outside(_ shown: Diagram) throws -> Diagram {
    try shown.applying([.setTitle("Written by an agent")])
  }

  /// Reads the value as a view's body does, and says whether a change to what it read is told.
  private static func track(_ read: () -> Bool) -> ObservedChange {
    let changed = ObservedChange()
    withObservationTracking {
      _ = read()
    } onChange: {
      changed.mark()
    }
    return changed
  }

  @Test(arguments: Reading.allCases, [true, false])
  func `undo and redo first read before the window loads light up after an outside change`(
    reading: Reading,
    undo isUndo: Bool,
  ) async throws {
    let (stage, document) = try Self.unloaded()
    let live = stage.live

    let loaded = Self.track { reading.isEnabled(in: live, undo: isUndo) }
    live.load(document, undoManager: stage.undoManager, isEditable: true)
    #expect(loaded.isMarked)
    #expect(!reading.isEnabled(in: live, undo: isUndo))

    let changed = Self.track { reading.isEnabled(in: live, undo: isUndo) }
    try stage.reload(Self.outside(live.diagram))
    if !isUndo {
      live.undo()
    }

    #expect(changed.isMarked)
    #expect(reading.isEnabled(in: live, undo: isUndo))
    #expect(live.history.undoNames == (isUndo ? [.outsideChange] : []))
    await stage.end()
  }

  @Test(arguments: Reading.allCases, [true, false])
  func `undo and redo follow the window turning read-only and back`(
    reading: Reading,
    undo isUndo: Bool,
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try stage.reload(Self.outside(live.diagram))
    if !isUndo {
      live.undo()
    }
    let document = try #require(live.document)
    try #require(reading.isEnabled(in: live, undo: isUndo))

    let refused = Self.track { reading.isEnabled(in: live, undo: isUndo) }
    live.load(document, undoManager: stage.undoManager, isEditable: false)
    #expect(refused.isMarked)
    #expect(!reading.isEnabled(in: live, undo: isUndo))

    let allowed = Self.track { reading.isEnabled(in: live, undo: isUndo) }
    live.load(document, undoManager: stage.undoManager, isEditable: true)
    #expect(allowed.isMarked)
    #expect(reading.isEnabled(in: live, undo: isUndo))
    await stage.end()
  }
}
