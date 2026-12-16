import CoreDiagram
import Foundation
@testable import AppUI

/// An undo manager that puts each step registered outside an undo or redo in a group of its
/// own, closed once the step is named, and keeps the diagram the window had committed when it
/// was. The app's undo manager groups by event, closing a group when the run loop finishes the
/// event; a test body makes several commits in one pass of the run loop, where a plain undo
/// manager would put them all in one group (measured: two registrations in one test body were
/// both taken back by one `undo()`).
final class StepUndoManager: UndoManager {
  /// The window whose commits are kept.
  weak var live: LiveDiagram?

  /// The diagram the window's document held as each step was named: one for each commit.
  private(set) var committed: [Diagram] = []

  /// The name given to each step registered outside an undo or redo, in order: one for each
  /// commit, and one for each undo or redo the window takes after a reload.
  private(set) var named: [String] = []

  /// Whether this opened the group the step being registered sits in.
  private var isStepOpen = false

  /// How many steps were registered outside an undo or redo: one for each commit.
  var steps: Int {
    committed.count
  }

  override init() {
    super.init()
    groupsByEvent = false
  }

  override func __registerUndoWithTarget(
    _ target: Any,
    handler: @escaping @MainActor (Any) -> Void,
  ) {
    if groupingLevel == 0, !isUndoing, !isRedoing {
      beginUndoGrouping()
      isStepOpen = true
    }
    super.__registerUndoWithTarget(target, handler: handler)
  }

  override func setActionName(_ actionName: String) {
    super.setActionName(actionName)
    if !isUndoing, !isRedoing {
      named.append(actionName)
    }
    if isStepOpen {
      isStepOpen = false
      endUndoGrouping()
      if let diagram = live?.document?.diagram {
        committed.append(diagram)
      }
    }
  }
}
