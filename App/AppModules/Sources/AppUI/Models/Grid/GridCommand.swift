import SwiftUI

/// The View menu's grid item, which shows or hides the dotted grid in every window: its title
/// names what choosing it does, as the HIG's toggled items do, "Show Grid" while the grid is
/// hidden and "Hide Grid" while it shows; its shortcut is Command-'. Dimmed with no setting to
/// change.
@MainActor
struct GridCommand {
  /// The item's shortcut.
  static let shortcut = KeyboardShortcut("'", modifiers: .command)

  /// The app's canvas settings, if any.
  let preference: CanvasPreferences?

  /// The item's title in the menu.
  var title: String {
    preference?.showsGrid == true ? "Hide Grid" : "Show Grid"
  }

  /// Whether the item can be chosen.
  var isEnabled: Bool {
    preference != nil
  }

  /// Shows the grid if hidden, else hides it.
  func perform() {
    preference?.showsGrid.toggle()
  }
}
