import SwiftUI

/// One entry of Insert ▸ Box: Choose Kind…, which opens the front window's "Add a Box"
/// popover (`AddBoxPopover`), then each kind as the Insert menu's table gives it.
enum BoxMenuEntry: Hashable, Sendable {
  /// Choose Kind…, Option-Command 1: the menu's twin of the toolbar's Box button.
  case chooseKind

  /// A box of a kind, one of `InsertItem.boxes`.
  case kind(InsertItem)

  /// The submenu: Choose Kind…, then the eight kinds in the skeleton's order.
  static let all: [Self] = [.chooseKind] + InsertItem.boxes.map(Self.kind)

  /// The entry's title in the menu.
  var title: String {
    switch self {
    case .chooseKind:
      "Choose Kind…"
    case let .kind(item):
      item.title
    }
  }

  /// The SF Symbol beside the title: a kind's; none for Choose Kind….
  var symbolName: String? {
    switch self {
    case .chooseKind:
      nil
    case let .kind(item):
      item.symbolName
    }
  }

  /// The entry's shortcut: Option-Command 1 for Choose Kind…; a kind's own, which is none.
  var shortcut: KeyboardShortcut? {
    switch self {
    case .chooseKind:
      KeyboardShortcut("1", modifiers: [.command, .option])
    case let .kind(item):
      item.shortcut
    }
  }

  /// Whether the entry can be chosen for the window's diagram: as the kinds can, when
  /// something can be inserted.
  @MainActor
  func isEnabled(in live: LiveDiagram?) -> Bool {
    switch self {
    case .chooseKind:
      live?.canInsert == true
    case let .kind(item):
      item.isEnabled(in: live)
    }
  }
}
