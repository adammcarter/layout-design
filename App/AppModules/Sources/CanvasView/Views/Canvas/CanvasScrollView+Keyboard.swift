import AppKit

/// The canvas as the window's keyboard focus, as any Mac view is: it takes the focus when its
/// window first shows it, unless another view has it, and at every press of the left button.
/// While it has the focus it answers the system's own Edit menu by name, Undo, Redo, Cut, Copy,
/// Paste, Delete and Select All, and the two delete keys, by asking the window's diagram
/// (`editing`); every other key goes on to the next responder untouched. While a text is edited
/// in place the text control has the focus, and the menu and the keys are its own: the canvas,
/// which lies behind the control in the chain of responders, answers none of them then.
extension CanvasScrollView: NSMenuItemValidation {
  /// The Edit menu's actions the canvas answers, with the command each carries out.
  private static let commands: [Selector: CanvasCommand] = [
    #selector(undo(_:)): .undo,
    #selector(redo(_:)): .redo,
    #selector(delete(_:)): .delete,
    #selector(selectAll(_:)): .selectAll,
    #selector(cut(_:)): .cut,
    #selector(copy(_:)): .copy,
    #selector(paste(_:)): .paste,
  ]

  override var acceptsFirstResponder: Bool {
    true
  }

  /// Takes the focus when offered it. The system's scrolling view on its own turns it down.
  override func becomeFirstResponder() -> Bool {
    true
  }

  /// Takes the focus when the window first shows the canvas and no other view has it. A motion
  /// of a canvas that has left its window ends.
  override func viewDidMoveToWindow() {
    super.viewDidMoveToWindow()
    endMotionNobodySees()
    guard let window, window.firstResponder === window else {
      return
    }

    window.makeFirstResponder(self)
  }

  /// Answers the Edit menu's actions only while the canvas itself has the focus, so that while the
  /// text
  /// control has it they go on past the canvas, as they would in any text field.
  override func responds(to aSelector: Selector?) -> Bool {
    guard let aSelector, Self.commands[aSelector] != nil else {
      return super.responds(to: aSelector)
    }

    return window?.firstResponder === self
  }

  /// The Edit menu's Undo: the window's diagram takes back its last step.
  @objc
  private func undo(_: Any?) {
    carryOut(.undo)
  }

  /// The Edit menu's Redo: the window's diagram brings back the step taken back last.
  @objc
  private func redo(_: Any?) {
    carryOut(.redo)
  }

  /// The Edit menu's Delete: the window's diagram deletes its selection.
  @objc
  private func delete(_: Any?) {
    carryOut(.delete)
  }

  /// The Edit menu's Cut: the window's diagram puts its selection on the pasteboard and deletes
  /// it.
  @objc
  private func cut(_: Any?) {
    carryOut(.cut)
  }

  /// The Edit menu's Copy: the window's diagram puts its selection on the pasteboard.
  @objc
  private func copy(_: Any?) {
    carryOut(.copy)
  }

  /// The Edit menu's Paste: the window's diagram adds what the pasteboard holds.
  @objc
  private func paste(_: Any?) {
    carryOut(.paste)
  }

  /// The Edit menu's Select All: the window's diagram selects everything in it.
  override func selectAll(_: Any?) {
    carryOut(.selectAll)
  }

  /// The delete key and the forward delete key, held with no modifier, delete the selection
  /// when it can be deleted, and Escape calls off an arrow armed from outside the canvas while
  /// one is. Any other key, either delete key when there is nothing to delete, and Escape with
  /// nothing armed, goes on to the next responder as the canvas had none of its own.
  override func keyDown(with event: NSEvent) {
    if let onCancelLink, Self.isEscapeKey(event) {
      onCancelLink()
      return
    }
    guard Self.isDeleteKey(event), let editing, editing.canPerform(.delete) else {
      super.keyDown(with: event)
      return
    }

    carryOut(.delete)
  }

  /// The commands that change the diagram, and with it the drawing's size.
  private static let changing: Set<CanvasCommand> = [.undo, .redo, .delete, .cut, .paste]

  /// Asks the window's diagram to carry out the command. One that changes the diagram makes the
  /// view the person's first, held where it is, so nothing the command leaves moves on screen.
  private func carryOut(_ command: CanvasCommand) {
    guard let editing else {
      return
    }

    if Self.changing.contains(command), editing.canPerform(command) {
      holdForCommand()
    }
    editing.perform(command)
  }

  /// Undo and Redo can be chosen as the window's diagram allows, and are named for the step
  /// each would take, "Undo Move" and so on, or plain "Undo" and "Redo" when dimmed; Cut, Copy,
  /// Paste, Delete and Select All can be chosen as it allows. The system asks each time the menu
  /// opens or a
  /// key equivalent is pressed. Any other item is left as it is.
  func validateMenuItem(_ item: NSMenuItem) -> Bool {
    guard let action = item.action, let command = Self.commands[action] else {
      return true
    }

    let isEnabled = editing?.canPerform(command) == true
    switch command {
    case .undo:
      item.title = Self.title("Undo", naming: isEnabled ? editing?.words(for: .undo) : nil)
    case .redo:
      item.title = Self.title("Redo", naming: isEnabled ? editing?.words(for: .redo) : nil)
    case .delete, .selectAll, .cut, .copy, .paste:
      break
    }
    return isEnabled
  }

  /// Whether the event is the delete key or the forward delete key with no modifier held.
  private static func isDeleteKey(_ event: NSEvent) -> Bool {
    let held = event.modifierFlags.intersection([.command, .control, .option, .shift])
    return held.isEmpty && (event.specialKey == .delete || event.specialKey == .deleteForward)
  }

  /// The item's title: the verb followed by the step's words, or the verb alone with none.
  private static func title(
    _ verb: String,
    naming words: String?,
  ) -> String {
    words.map { words in
      "\(verb) \(words)"
    } ?? verb
  }
}
