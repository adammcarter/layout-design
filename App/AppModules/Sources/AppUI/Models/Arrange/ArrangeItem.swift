import CanvasView
import CoreBehaviour
import SwiftUI

/// One item of the Arrange menu: Bring to Front, Send to Back, an Align line, a Distribute axis,
/// Tidy Up, Group or Ungroup, with its title, shortcut and history step. The one table the menu
/// is built from (`ArrangeMenuEntry` places each item in it).
enum ArrangeItem: Hashable, Sendable {
  /// The selection brought in front of everything else of its sort.
  case bringToFront

  /// The selection sent behind everything else of its sort.
  case sendToBack

  /// The selection lined up on an edge or a middle, in the Align submenu.
  case align(AlignLine)

  /// The selection spaced out evenly, in the Distribute submenu.
  case distribute(DistributeAxis)

  /// The whole diagram, or the selected boxes and groups, laid out again by the automatic layout.
  case tidyUp

  /// The selected boxes put in a new group.
  case group

  /// The selected groups taken away, keeping what they held.
  case ungroup

  /// The Align submenu: left, centre and right, then top, middle and bottom.
  static let aligns: [Self] = AlignLine.allCases.map(Self.align)

  /// The Distribute submenu: horizontally, then vertically.
  static let distributes: [Self] = DistributeAxis.allCases.map(Self.distribute)

  /// Every item, in the menu's order.
  static let all: [Self] = [.bringToFront, .sendToBack] + aligns + distributes
    + [.tidyUp, .group, .ungroup]

  /// The item's title in the menu.
  var title: String {
    switch self {
    case .bringToFront: "Bring to Front"
    case .sendToBack: "Send to Back"
    case .align(.left): "Left"
    case .align(.centre): "Centre"
    case .align(.right): "Right"
    case .align(.top): "Top"
    case .align(.middle): "Middle"
    case .align(.bottom): "Bottom"
    case .distribute(.horizontal): "Horizontally"
    case .distribute(.vertical): "Vertically"
    case .tidyUp: "Tidy Up"
    case .group: "Group"
    case .ungroup: "Ungroup"
    }
  }

  /// The item's shortcut: Shift-Command ] and [ for the
  /// front and the back, Option-Command L to tidy up, Command G to group and Shift-Command G to
  /// ungroup; none for the others.
  var shortcut: KeyboardShortcut? {
    switch self {
    case .bringToFront: KeyboardShortcut("]", modifiers: [.command, .shift])
    case .sendToBack: KeyboardShortcut("[", modifiers: [.command, .shift])
    case .tidyUp: KeyboardShortcut("l", modifiers: [.command, .option])
    case .group: KeyboardShortcut("g", modifiers: .command)
    case .ungroup: KeyboardShortcut("g", modifiers: [.command, .shift])
    case .align, .distribute: nil
    }
  }

  /// The history step the item saves, which names it in Undo and Redo.
  var stepName: CanvasHistory.StepName {
    switch self {
    case .bringToFront: .bringToFront
    case .sendToBack: .sendToBack
    case .align: .align
    case .distribute: .distribute
    case .tidyUp: .tidyUp
    case .group: .group
    case .ungroup: .ungroup
    }
  }

  /// Whether the item can be chosen for the window's diagram: never with none; otherwise when
  /// nothing is under way or being saved and the item would change something.
  @MainActor
  func isEnabled(in live: LiveDiagram?) -> Bool {
    guard let live else {
      return false
    }

    return switch self {
    case .bringToFront: live.canReorder(.front)
    case .sendToBack: live.canReorder(.back)
    case let .align(line): live.canAlign(line)
    case let .distribute(axis): live.canDistribute(axis)
    case .tidyUp: live.canTidyUp
    case .group: live.canGroup
    case .ungroup: live.canUngroup
    }
  }

  /// Carries the item out on the window's diagram, holding the canvas where it is first.
  /// Ignored unless it can be chosen.
  @MainActor
  func perform(
    in live: LiveDiagram,
    zoom: CanvasZoom?,
  ) {
    guard isEnabled(in: live) else {
      return
    }

    zoom?.holdForChange()
    switch self {
    case .bringToFront: live.reorder(.front)
    case .sendToBack: live.reorder(.back)
    case let .align(line): live.align(line)
    case let .distribute(axis): live.distribute(axis)
    case .tidyUp: live.tidyUp()
    case .group: live.groupSelection()
    case .ungroup: live.ungroupSelection()
    }
  }
}
