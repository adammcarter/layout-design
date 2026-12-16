import CoreBehaviour
import CoreDiagram
import CorePresets

/// The Arrange menu's commands on the selection: Bring to Front and Send to Back, Align,
/// Distribute, Tidy Up, Group and Ungroup, each one call through the store and one step named
/// for it. A refusal or a failed save changes nothing and records nothing; a file that cannot be
/// read or written is told to the person. Each is ignored while anything is under way or being
/// saved.
extension LiveDiagram {
  /// Whether an Arrange command can run: nothing is under way or being saved.
  private var canArrange: Bool {
    !isBusy && session.isAtRest
  }

  /// Whether the selection can be brought to the front or sent to the back: an Arrange command
  /// can run, and what is drawn over what would change (`CanvasSession.reordering`).
  func canReorder(_ move: OrderMove) -> Bool {
    canArrange && !session.reordering(move, on: baseScene, of: diagram).isEmpty
  }

  /// Brings the selection to the front, or sends it to the back; once saved it is one step,
  /// named Bring to Front or Send to Back. Ignored unless `canReorder(_:)`.
  func reorder(_ move: OrderMove) {
    guard canReorder(move) else {
      return
    }

    commit(
      session.reordering(move, on: baseScene, of: diagram),
      as: move == .front ? .bringToFront : .sendToBack,
    )
  }

  /// Whether the selection can be lined up on the line: an Arrange command can run, and
  /// something would move (`CanvasSession.alignment`).
  func canAlign(_ line: AlignLine) -> Bool {
    canArrange && !session.alignment(line, on: baseScene, of: diagram).isEmpty
  }

  /// Lines the selection up on the line; once saved it is one step, named Align. Ignored unless
  /// `canAlign(_:)`.
  func align(_ line: AlignLine) {
    guard canAlign(line) else {
      return
    }

    commit(session.alignment(line, on: baseScene, of: diagram), as: .align)
  }

  /// Whether the selection can be spaced out along the axis: an Arrange command can run, and
  /// something would move (`CanvasSession.distribution`).
  func canDistribute(_ axis: DistributeAxis) -> Bool {
    canArrange && !session.distribution(axis, on: baseScene, of: diagram).isEmpty
  }

  /// Spaces the selection out evenly along the axis; once saved it is one step, named
  /// Distribute. Ignored unless `canDistribute(_:)`.
  func distribute(_ axis: DistributeAxis) {
    guard canDistribute(axis) else {
      return
    }

    commit(session.distribution(axis, on: baseScene, of: diagram), as: .distribute)
  }

  /// Whether the diagram, or the selection, can be laid out again: an Arrange command can run,
  /// and something would change (`CanvasSession.tidying`).
  var canTidyUp: Bool {
    canArrange && !session.tidying(on: baseScene, of: diagram, measurer: measurer).isEmpty
  }

  /// Lays the whole diagram out again with nothing selected, or else the selected boxes and
  /// groups in place; once saved it is one step, named Tidy Up, and the selection is as it was.
  /// Ignored unless `canTidyUp`.
  func tidyUp() {
    guard canArrange else {
      return
    }

    let edits = session.tidying(on: baseScene, of: diagram, measurer: measurer)
    guard !edits.isEmpty else {
      return
    }

    commit(edits, as: .tidyUp)
  }

  /// Whether the selected shapes can be put in a new group: an Arrange command can run, and they
  /// share one container (`CanvasSession.grouping`).
  var canGroup: Bool {
    canArrange && grouping != nil
  }

  /// Puts the selected shapes in a new group, a group as the Insert menu makes one, titled
  /// Group; once saved it is one step, named Group, the group alone is selected and its name is
  /// edited at once. Ignored unless `canGroup`.
  func groupSelection() {
    guard canArrange, let grouping else {
      return
    }

    commit(grouping.edits, as: .group) { [weak self] in
      self?.beginTextEdit(of: grouping.item)
    }
  }

  /// Whether a selected group can be taken away: an Arrange command can run, and a group is
  /// selected (`CanvasSession.ungrouping`).
  var canUngroup: Bool {
    canArrange && session.ungrouping(on: baseScene, of: diagram) != nil
  }

  /// Takes the selected groups away, keeping what they held where it was drawn; once saved it
  /// is one step, named Ungroup, and what they held is selected. Ignored unless `canUngroup`.
  func ungroupSelection() {
    guard canArrange, let ungrouping = session.ungrouping(on: baseScene, of: diagram) else {
      return
    }

    commit(ungrouping.edits, as: .ungroup) { [weak self] in
      self?.select(ungrouping.selection)
    }
  }

  /// What the Edit menu calls a step of the Arrange menu; plain "Arrange" for any other step.
  nonisolated static func arrangeWords(for name: CanvasHistory.StepName) -> String {
    switch name {
    case .bringToFront: "Bring to Front"
    case .sendToBack: "Send to Back"
    case .align: "Align"
    case .distribute: "Distribute"
    case .tidyUp: "Tidy Up"
    case .group: "Group"
    case .ungroup: "Ungroup"
    default: "Arrange"
    }
  }

  /// The session's grouping of the selection with a new group from the preset.
  private var grouping: Insertion? {
    guard let standIn = Self.standIn else {
      return nil
    }

    let template = ShapePreset.group.makeShape(
      id: standIn,
      title: InsertItem.startingTitle(for: .group),
      subtitle: "",
      detail: "",
      container: nil,
    )
    return session.grouping(with: template, on: baseScene, of: diagram)
  }
}
