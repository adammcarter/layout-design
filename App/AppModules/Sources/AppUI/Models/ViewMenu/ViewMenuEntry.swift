/// One entry of the View menu's own items, all in the one group they share ahead of the system's
/// items: the zoom commands, then the grid item and the snapping items in a section of their own.
enum ViewMenuEntry: Hashable, Sendable {
  /// A zoom command (`ZoomCommand`).
  case zoom(ZoomCommand)
  /// Show Grid or Hide Grid (`GridCommand`).
  case grid
  /// Snap to Grid or Snap to Boxes (`SnapCommand`).
  case snap(SnapCommand)
  /// A line between sections, numbered so that each is its own entry.
  case divider(Int)

  /// The View menu's own entries, in order.
  static let all: [Self] = ZoomCommand.viewMenu.map(Self.zoom)
    + [.divider(1), .grid]
    + SnapCommand.allCases.map(Self.snap)
    + [.divider(2)]
}
