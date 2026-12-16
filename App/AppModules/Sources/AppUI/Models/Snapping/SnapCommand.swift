/// The View menu's snapping items, each a checkmark item for one of the app's canvas settings,
/// checked while that setting is on: Snap to Grid, then Snap to Boxes. No shortcuts. Dimmed with
/// no settings to change.
enum SnapCommand: Hashable, Sendable, CaseIterable {
  /// Whether a drag puts what it moves on the grid.
  case toGrid
  /// Whether a drag clicks into line with other boxes.
  case toBoxes

  /// The item's title in the menu.
  var title: String {
    switch self {
    case .toGrid: "Snap to Grid"
    case .toBoxes: "Snap to Boxes"
    }
  }

  /// Whether the items can be chosen: only with settings to change.
  static func isEnabled(with preferences: CanvasPreferences?) -> Bool {
    preferences != nil
  }

  /// Whether the item's setting is on; off with no settings.
  @MainActor
  func isOn(in preferences: CanvasPreferences?) -> Bool {
    switch self {
    case .toGrid: preferences?.snapsToGrid ?? false
    case .toBoxes: preferences?.snapsToBoxes ?? false
    }
  }

  /// Turns the item's setting on or off; nothing with no settings.
  @MainActor
  func set(
    _ isOn: Bool,
    in preferences: CanvasPreferences?,
  ) {
    switch self {
    case .toGrid: preferences?.snapsToGrid = isOn
    case .toBoxes: preferences?.snapsToBoxes = isOn
    }
  }
}
