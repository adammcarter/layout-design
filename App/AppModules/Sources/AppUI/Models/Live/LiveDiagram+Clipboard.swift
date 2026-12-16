import CoreBehaviour

/// Copy, Cut and Paste of the window's boxes, groups, notes and arrows, through its pasteboard.
extension LiveDiagram {
  /// Whether Cut and Copy can be chosen: something is selected, and nothing is under way or
  /// being saved.
  var canCopy: Bool {
    !isBusy && !session.selection.isEmpty && session.isAtRest
  }

  /// Whether Paste can be chosen: the pasteboard holds diagram items, and nothing is under way
  /// or being saved.
  var canPaste: Bool {
    !isBusy && session.isAtRest && clipboard.holdsItems
  }

  /// Puts the selection on the pasteboard, as `DiagramFragment.init(copying:of:on:)` takes it,
  /// in place of what was there. Ignored unless `canCopy`; with nothing selected that is copied,
  /// such as an arrow alone, the pasteboard stays as it was.
  func copy() {
    guard canCopy, let fragment = session.copying(on: baseScene, of: diagram) else {
      return
    }

    clipboard.write(fragment)
  }

  /// Puts the selection on the pasteboard as Copy does, then deletes it as Delete does, in one
  /// call; once saved it is one step, named Cut. With nothing selected that is copied, such as an
  /// arrow alone, the pasteboard stays as it was and the selection is still deleted. A refusal
  /// deletes nothing and records nothing, and the pasteboard keeps the copy. Ignored unless
  /// `canCopy`, and when the window cannot commit.
  func cut() {
    guard canCopy, canCommit else {
      return
    }

    if let fragment = session.copying(on: baseScene, of: diagram) {
      clipboard.write(fragment)
    }
    commit(session.deletion(on: baseScene, of: diagram), as: .cut)
  }

  /// Adds what the pasteboard holds to the diagram in one call
  /// (`DiagramFragment.pasting(into:on:step:)`), 20 across and down from where it was copied
  /// for the first paste of it in this window, 20 further for each paste after; once saved it is
  /// one step, named Paste, and what it added is the selection. A refusal or a failed save
  /// changes nothing and records nothing. Ignored unless `canPaste`, and when the pasteboard
  /// holds nothing that is a diagram.
  func paste() {
    let change = clipboard.change
    let step = clipboard.nextStep
    guard canPaste, let fragment = clipboard.read() else {
      return
    }

    let edits = fragment.pasting(into: diagram, on: baseScene, step: step)
    guard !edits.isEmpty else {
      return
    }

    commit(edits, as: .paste) { [weak self] in
      self?.clipboard.pasted(step: step, at: change)
    }
  }
}
