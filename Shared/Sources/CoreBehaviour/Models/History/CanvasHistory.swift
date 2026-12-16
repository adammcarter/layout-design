import CoreDiagram

/// What one window can undo and redo: each step the person took, kept as the edits that were
/// applied and the edits that take them back, and each change that came from outside, kept as
/// the whole diagram before it and the whole diagram after. There is one per window, it lives
/// only while the window is open, and it is never saved.
///
/// A step is recorded once it is committed. Undo hands out what takes a step back, and redo
/// what brings it again, exactly as it was; whoever applies it then confirms, and the step
/// moves to the other side as it is, or rejects, and that step and every older one on its side
/// are dropped. The steps are one list in the order they happened, so a step is only ever
/// taken back from the diagram it was recorded on.
public struct CanvasHistory: Equatable, Sendable {
  /// What a step is called in the Edit menu.
  public enum StepName: Equatable, Sendable {
    /// Boxes and notes dragged to a new place.
    case move

    /// A box given a new size by one of its handles.
    case resize

    /// Two boxes joined by an arrow drawn from a box's dot.
    case connect

    /// A box's title, a note's text or an arrow's label typed in place.
    case typing

    /// The selected boxes, groups, notes and arrows deleted, with what went with them.
    case delete

    /// Copied boxes, groups, notes and arrows added again from the pasteboard.
    case paste

    /// The selected boxes, groups, notes and arrows put on the pasteboard and deleted.
    case cut

    /// A box, shape, text or note added from the Insert menu, or two boxes joined by it.
    case insert

    /// The selected boxes, groups, notes and arrows brought in front of the others.
    case bringToFront

    /// The selected boxes, groups, notes and arrows sent behind the others.
    case sendToBack

    /// The selected boxes, groups and notes lined up on an edge or a middle.
    case align

    /// The selected boxes, groups and notes spaced out evenly.
    case distribute

    /// The selected boxes put in a new group.
    case group

    /// The selected groups taken away, keeping what they held.
    case ungroup

    /// The whole diagram, or the selected boxes and groups, laid out again by the automatic
    /// layout.
    case tidyUp

    /// The selected box made another kind or another shape.
    case changeKind

    /// The selected box given another status, or none.
    case changeStatus

    /// The diagram changed by something other than this window, such as another app saving
    /// the file.
    case outsideChange
  }

  /// What undo or redo hands out to apply: edits to the diagram shown, or a whole diagram to
  /// show instead.
  public enum Change: Equatable, Sendable {
    /// Edits to apply to the diagram shown.
    case edits([DiagramEdit])

    /// The whole diagram to show instead of the one shown.
    case diagram(Diagram)

    /// The diagram after the change, from the diagram shown.
    ///
    /// - Throws: The `DiagramError` the diagram's rules refuse the edits with.
    public func applied(to shown: Diagram) throws(DiagramError) -> Diagram {
      switch self {
      case let .edits(edits):
        try shown.applying(edits)
      case let .diagram(whole):
        whole
      }
    }
  }

  /// One step: what brings it again, what takes it back, and its name.
  private struct Step: Equatable, Sendable {
    let forward: Change
    let backward: Change
    let name: StepName
  }

  /// Which side the step handed out last came from.
  private enum Side: Equatable, Sendable {
    case undo
    case redo
  }

  /// The most steps kept on each side; the oldest goes first.
  private static let limit = 100

  private var undoSteps: [Step] = []
  private var redoSteps: [Step] = []

  /// The side of the step handed out and not yet confirmed or rejected.
  private var handedOut: Side?

  /// The name of the step undo would take back; none when there is nothing to undo.
  public var undoName: StepName? {
    undoSteps.last?.name
  }

  /// The name of the step redo would bring again; none when there is nothing to redo.
  public var redoName: StepName? {
    redoSteps.last?.name
  }

  /// The names of every step undo would take back, the oldest first.
  public var undoNames: [StepName] {
    undoSteps.map(\.name)
  }

  /// A history with nothing to undo or redo.
  public init() {}

  /// Records a step the store saved: the edits, made on the diagram before them, and their
  /// reverse against it. Nothing is left to redo. A batch that cannot be reversed leaves
  /// nothing to undo either.
  public mutating func record(
    _ edits: [DiagramEdit],
    on before: Diagram,
    as name: StepName,
  ) {
    handedOut = nil
    redoSteps = []
    guard let reversed = try? before.reversing(edits) else {
      undoSteps = []
      return
    }

    push(Step(forward: .edits(edits), backward: .edits(reversed), name: name), on: .undo)
  }

  /// Records a change from outside as one step: the whole diagram shown before it and the whole
  /// diagram after. Nothing is left to redo.
  public mutating func recordOutsideChange(
    from before: Diagram,
    to after: Diagram,
  ) {
    handedOut = nil
    redoSteps = []
    push(
      Step(forward: .diagram(after), backward: .diagram(before), name: .outsideChange),
      on: .undo,
    )
  }

  /// Drops every step redo would bring again, and keeps what undo would take back.
  public mutating func dropRedo() {
    handedOut = nil
    redoSteps = []
  }

  /// What takes the newest step back, to apply now; none when there is nothing to undo. The
  /// step stays until it is confirmed or rejected.
  public mutating func undo() -> Change? {
    handOut(from: .undo)
  }

  /// What brings the step taken back last again, exactly as it was, to apply now; none when
  /// there is nothing to redo. The step stays until it is confirmed or rejected.
  public mutating func redo() -> Change? {
    handOut(from: .redo)
  }

  /// The store took the edits handed out last: the step moves to the other side as it is.
  public mutating func confirm() {
    guard let side = handedOut, let step = steps(on: side).last else {
      return
    }

    handedOut = nil
    removeNewest(from: side)
    push(step, on: side == .undo ? .redo : .undo)
  }

  /// The store refused the edits handed out last: that step and every older one on its side
  /// are dropped, and the other side stays.
  public mutating func reject() {
    guard let side = handedOut else {
      return
    }

    handedOut = nil
    switch side {
    case .undo:
      undoSteps = []
    case .redo:
      redoSteps = []
    }
  }

  private mutating func handOut(from side: Side) -> Change? {
    guard let step = steps(on: side).last else {
      return nil
    }

    handedOut = side
    return side == .undo ? step.backward : step.forward
  }

  private func steps(on side: Side) -> [Step] {
    side == .undo ? undoSteps : redoSteps
  }

  private mutating func removeNewest(from side: Side) {
    switch side {
    case .undo:
      undoSteps.removeLast()
    case .redo:
      redoSteps.removeLast()
    }
  }

  private mutating func push(
    _ step: Step,
    on side: Side,
  ) {
    switch side {
    case .undo:
      undoSteps.append(step)
      undoSteps.removeFirst(max(undoSteps.count - Self.limit, 0))
    case .redo:
      redoSteps.append(step)
      redoSteps.removeFirst(max(redoSteps.count - Self.limit, 0))
    }
  }
}
