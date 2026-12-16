import AppKit
import CanvasRender
import CanvasView
import CoreBehaviour
import CoreDiagram
import CorePresets
import Foundation
import Observation

/// The diagram one window shows: the one its system document holds, which this hands every
/// committed change to. It keeps the window's scene, worked out again only when the diagram it
/// shows changes, and what the person is doing with the pointer in the window, which is never
/// saved. A drag shows its shapes where it takes them, and a drop commits them. An arrow drawn
/// from a box's dot to another box is committed as a plain arrow. Each commit happens in the
/// event that made it and is one step on the document's undo manager; undo and redo step this
/// window's history, through that undo manager when its top step is the same one. Copy, Cut and
/// Paste go through the pasteboard it was given.
@MainActor
@Observable
final class LiveDiagram {
  /// The committed diagram, which the document holds too.
  private(set) var diagram: Diagram

  /// What the person is doing with the pointer in this window. Changed only here and by this
  /// type's own extensions.
  var session = CanvasSession()

  /// What this window can undo and redo, kept while it shows one file, across the system's
  /// reloads of it.
  private(set) var history = CanvasHistory()

  /// The last change from outside, which the window hands its canvas with the scene it made;
  /// none until a reload changes the diagram while nothing is under way.
  private(set) var outsideChange: OutsideChange?

  /// What changes from outside did, newest first, for the toolbar's Agents popover.
  private(set) var recentChanges = RecentChanges()

  /// The pasteboard Copy and Cut write to and Paste reads from, and how far this window's
  /// pastes of what it holds have stepped.
  @ObservationIgnored
  var clipboard: DiagramClipboard

  /// The diagram the window last showed and its scene with nothing marked, once worked out.
  @ObservationIgnored
  private var built: (diagram: Diagram, scene: DiagramScene)?

  /// The system document that holds every committed diagram, once the window has loaded one.
  /// Observed, as the undo manager and `isEditable` are: `canCommit` reads all three, and a
  /// view that reads Undo or Redo before the window loads reads nothing else.
  private(set) var document: DiagramDocument?

  /// The document's undo manager, which holds one step for each commit.
  private(set) var undoManager: UndoManager?

  /// Whether the window may change its document.
  private(set) var isEditable = false

  @ObservationIgnored
  let measurer: any TextMeasuring

  /// The app's canvas settings, whose snapping a drag takes when it begins; with none, a drag
  /// clicks into line with other boxes and not onto the grid.
  @ObservationIgnored
  let preferences: CanvasPreferences?

  /// What the window registers its steps that go forward under, so a commit, which leaves
  /// nothing to redo, can take them off the undo manager; those that go back are under the window
  /// itself.
  @ObservationIgnored
  private let forwardSteps = NSObject()

  /// The key under which each undo-manager step of the window says whether it steps the history
  /// back (`true`) or forward (`false`).
  static let stepsBackKey = UndoManager.UserInfoKey(rawValue: "LiveDiagram.stepsBack")

  /// The most steps the undo manager keeps, as many as the history keeps.
  static let levelsOfUndo = 100

  /// What the window draws: the diagram as the session shows it, a text being edited in place
  /// as typed so far, with the selection marked, the selection box being drawn, if any, the
  /// guides of a drag clicked into line, the arrow being drawn from a box's dot, if any, and the
  /// text control over a text being edited in place, if any.
  var scene: DiagramScene {
    let base = baseScene
    return base.selecting(session.selection)
      .showing(selectionBox: session.selectionBox)
      .showing(guides: session.guides)
      .showing(link: session.link ?? session.armedLink)
      .showing(textEditor: base.textEditor(for: session.textEdit, measurer: measurer))
  }

  /// Whether a change can be committed: the window has a document to hold it, an undo manager
  /// to hold its step, and leave to change the document.
  var canCommit: Bool {
    isEditable && document != nil && undoManager != nil
  }

  /// Whether Delete can be chosen: something is selected, and nothing is under way.
  var canDelete: Bool {
    !isBusy && session.canDelete
  }

  /// Whether there is a step to undo, and leave to change the document (`canCommit`).
  var canUndo: Bool {
    canCommit && history.undoName != nil
  }

  /// Whether there is a step to redo, and leave to change the document (`canCommit`).
  var canRedo: Bool {
    canCommit && history.redoName != nil
  }

  /// Whether the pointer holds a drag or an arrow, or a text is being edited in place: undo and
  /// redo wait.
  var isBusy: Bool {
    session.isDragging || session.isLinking || session.isEditingText
  }

  /// The scene of the diagram as the session shows it, with nothing marked: worked out the
  /// first time it is read after that diagram changes, and kept.
  var baseScene: DiagramScene {
    let shown = session.shown(diagram)
    if let built, built.diagram == shown {
      return built.scene
    }

    let scene = DiagramScene(diagram: shown, measurer: measurer)
    built = (shown, scene)
    return scene
  }

  /// A window's diagram. Nothing is worked out until the scene is first read. An arrow drawn
  /// in the window is a plain one. Copy, Cut and Paste use the pasteboard, by default the
  /// general one every app shares.
  init(
    diagram: Diagram,
    measurer: any TextMeasuring = CoreTextMeasurer(),
    pasteboard: NSPasteboard = .general,
    preferences: CanvasPreferences? = nil,
  ) {
    self.diagram = diagram
    self.measurer = measurer
    self.preferences = preferences
    clipboard = DiagramClipboard(pasteboard)
    session.linkTemplate = Self.plainArrow
  }

  /// The plain arrow's look, with stand-in ids the session replaces.
  private static var plainArrow: DiagramConnector? {
    guard let standIn = try? ItemIdentifier(validating: "arrow") else {
      return nil
    }

    return ConnectorPreset.plain.makeConnector(
      id: standIn,
      from: standIn,
      to: standIn,
      label: "",
      subtitle: "",
    )
  }

  /// Takes one step of the person's pointer. A press first takes the app's snapping settings, if
  /// any, for the drag it may begin. A change to the selection marks the scene
  /// again without working it out again. A drop commits its shapes at once. While an arrow is
  /// armed from the selection bar, the step goes to it instead (`CanvasSession.handleArmed`).
  func pointer(_ input: PointerInput) {
    if case .pressed = input, let preferences {
      session.snapRules = preferences.snapRules
    }
    if session.isLinkArmed {
      session.handleArmed(input, on: baseScene, of: diagram)
    } else {
      session.handle(input, on: baseScene, of: diagram)
    }
    if session.isAwaitingSave {
      commitDrop()
    }
  }

  /// The text control over an item reported as the outcome says. A change shows at once, as it
  /// will be committed; an end with a new text commits it, as a drop does; the same text, or a
  /// cancel, ends the edit and shows the committed diagram again.
  func textEdit(_ outcome: TextEditOutcome) {
    session.endTextEdit(outcome, on: diagram)
    if session.isAwaitingSave {
      commitDrop()
    }
  }

  /// Deletes the selection, with what goes with it, as one step named Delete. Ignored unless
  /// `canDelete`.
  func delete() {
    guard canDelete else {
      return
    }

    commit(session.deletion(on: baseScene, of: diagram), as: .delete)
  }

  /// Commits a batch the window made itself as one step with the name; a paste then selects what
  /// it added, and `committed` runs. A batch the diagram's rules refuse changes nothing and
  /// records nothing, and so does any batch while the window cannot change its document.
  func commit(
    _ edits: [DiagramEdit],
    as name: CanvasHistory.StepName,
    then committed: () -> Void = {},
  ) {
    guard apply(edits, as: name) else {
      return
    }

    if name == .paste {
      session.pasted(edits)
    }
    committed()
  }

  /// Starts editing the text of the named item at once, as a double-click on it does.
  func beginTextEdit(of item: ItemIdentifier) {
    session.beginTextEdit(of: item, on: baseScene, of: diagram)
  }

  /// Selects exactly the items, as a committed ungroup selects what the groups held.
  func select(_ items: Set<ItemIdentifier>) {
    session.select(items)
  }

  /// Selects the arrow a committed batch added, as a committed arrow drawn from a dot is.
  func selectAdded(_ edits: [DiagramEdit]) {
    session.saved(edits)
  }

  /// Selects every box, group, note and arrow the window shows.
  func selectAll() {
    session.selectAll(in: baseScene)
  }

  /// Takes the history's newest step back. Ignored while the pointer holds a drag or an arrow,
  /// or a text is being edited in place (`take(stepBack:)`).
  func undo() {
    take(stepBack: true)
  }

  /// Brings back the history's step taken back last. Ignored while the pointer holds a drag or
  /// an arrow, or a text is being edited in place (`take(stepBack:)`).
  func redo() {
    take(stepBack: false)
  }

  /// Shows the document's diagram and changes it from now on. A new document object with the
  /// same undo manager, which only a document the window already shows has, is the system
  /// reading the file again (another app's save, Revert, Restore): the window keeps its
  /// history, a diagram unlike the one shown is one more step, an outside change, and nothing is
  /// registered (`reload(_:on:)`). Any other document object, or another undo manager, starts
  /// afresh: this window's steps leave the old undo manager, the history is emptied and nothing
  /// is registered. Either way a shape or note the diagram no longer has leaves the selection,
  /// and the zoom and place stay. The same document again changes only whether the window may
  /// change it.
  func load(
    _ newDocument: DiagramDocument,
    undoManager newUndoManager: UndoManager?,
    isEditable newIsEditable: Bool,
  ) {
    isEditable = newIsEditable
    guard newDocument !== document || newUndoManager !== undoManager else {
      return
    }

    if let newUndoManager, newUndoManager === undoManager {
      reload(newDocument, on: newUndoManager)
      return
    }

    undoManager?.removeAllActions(withTarget: self)
    undoManager?.removeAllActions(withTarget: forwardSteps)
    document = newDocument
    undoManager = newUndoManager
    undoManager?.levelsOfUndo = Self.levelsOfUndo
    history = CanvasHistory()
    show(newDocument.diagram)
  }

  /// Takes the system's new document object for the file the window shows: a diagram unlike the
  /// one shown is recorded as an outside change and shown, and handed to the window as one
  /// (`outsideChange`), and nothing is left to redo. The window's steps leave the undo manager,
  /// since they refer to what it showed before, and nothing is registered: the system counts a
  /// registered step as an edit, and the file now holds what the window shows. The history keeps
  /// every step, and `undo()` and `redo()` take them.
  private func reload(
    _ newDocument: DiagramDocument,
    on manager: UndoManager,
  ) {
    let before = diagram
    let after = newDocument.diagram
    document = newDocument
    if after == before {
      history.dropRedo()
    } else {
      history.recordOutsideChange(from: before, to: after)
      show(after)
      handOver(from: before, to: after)
    }

    manager.removeAllActions(withTarget: self)
    manager.removeAllActions(withTarget: forwardSteps)
  }

  /// Takes the history's step one way, in the person's event: through the undo manager when one
  /// of its top steps is the window's and takes exactly that step, so the system counts the
  /// change as undone or redone; otherwise, as after a reload, by taking it here and registering
  /// the opposite step, so the system counts it as an edit the person made. Ignored while
  /// something is under way or the window cannot change its document.
  private func take(stepBack isBack: Bool) {
    guard !isBusy, canCommit, let undoManager else {
      return
    }

    if takes(isBack, name: undoManager.undoActionName, key: undoManager.undoActionUserInfoValue) {
      undoManager.undo()
    } else if takes(
      isBack,
      name: undoManager.redoActionName,
      key: undoManager.redoActionUserInfoValue,
    ) {
      undoManager.redo()
    } else {
      step(undoing: isBack)
    }
  }

  /// Whether an undo-manager step, by its name and what it says under `stepsBackKey`, is the
  /// window's and takes the history's next step that way.
  private func takes(
    _ isBack: Bool,
    name: String,
    key value: (UndoManager.UserInfoKey) -> Any?,
  ) -> Bool {
    guard let stepsBack = value(Self.stepsBackKey) as? Bool, stepsBack == isBack,
          let step = isBack ? history.undoName : history.redoName
    else {
      return false
    }

    return name == Self.words(for: step)
  }

  /// Hands the window the change from outside, under a number of its own, unless something is
  /// under way; the same change made again is handed over again.
  private func handOver(
    from before: Diagram,
    to after: Diagram,
  ) {
    guard !isBusy else {
      return
    }

    let change = OutsideChange(
      number: (outsideChange?.number ?? 0) + 1,
      from: before,
      to: after,
    )
    outsideChange = change
    recentChanges.record(change.difference, from: before, to: after)
  }

  /// Shows a committed diagram and hands it to the document. One equal to the diagram shown
  /// changes nothing; any other is worked out again when the scene is next read, and a shape or
  /// note it no longer has leaves the selection.
  private func show(_ newDiagram: Diagram) {
    guard newDiagram != diagram else {
      return
    }

    diagram = newDiagram
    document?.hold(newDiagram)
    session.follow(newDiagram)
  }

  /// Commits the edits of a drop, if there are any, named for what the pointer was doing:
  /// typing, a connect, a resize or a move; a committed arrow becomes the selection. Then ends
  /// the drop, so a refused one puts the shapes back.
  private func commitDrop() {
    defer {
      session.settle()
    }

    let edits = session.edits(on: diagram)
    let name: CanvasHistory.StepName = if session.isEditingText {
      .typing
    } else if session.isLinking {
      .connect
    } else {
      session.isResizing ? .resize : .move
    }
    if apply(edits, as: name) {
      session.saved(edits)
    }
  }

  /// Applies the edits under the diagram's rules, shows the result and hands it to the
  /// document, records the step and registers it with the undo manager, all at once. Whether
  /// they were committed: nothing is, with no edits, a refusal, or no document, undo manager or
  /// leave to change it.
  private func apply(
    _ edits: [DiagramEdit],
    as name: CanvasHistory.StepName,
  ) -> Bool {
    guard canCommit, !edits.isEmpty, let after = try? diagram.applying(edits) else {
      return false
    }

    let before = diagram
    show(after)
    history.record(edits, on: before, as: name)
    undoManager?.removeAllActions(withTarget: forwardSteps)
    register(name, undoing: true)
    return true
  }

  /// Registers the step with the undo manager under its words, saying which way it goes
  /// (`stepsBackKey`): undoing takes the history's newest step back, else brings back the one
  /// taken back last (under `forwardSteps`).
  private func register(
    _ name: CanvasHistory.StepName,
    undoing isUndo: Bool,
  ) {
    undoManager?
      .registerUndo(withTarget: isUndo ? self as AnyObject : forwardSteps) { [weak self] _ in
        self?.step(undoing: isUndo)
      }
    undoManager?.setActionUserInfoValue(isUndo, forKey: Self.stepsBackKey)
    undoManager?.setActionName(Self.words(for: name))
  }

  /// Takes the history's next step, as the undo manager or `take(stepBack:)` asks, applies it
  /// and registers the opposite step, so redo follows undo and undo follows redo.
  private func step(undoing isUndo: Bool) {
    guard let change = isUndo ? history.undo() : history.redo(),
          let after = try? change.applied(to: diagram)
    else {
      history.reject()
      return
    }

    show(after)
    history.confirm()
    guard let name = isUndo ? history.redoName : history.undoName else {
      return
    }

    register(name, undoing: !isUndo)
  }
}
