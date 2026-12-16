import CanvasView
import CorePresets

/// One thing the selection bar does to what is selected, with its tooltip and symbol.
/// Every one holds the canvas where it is first, as the app's own
/// menus do, and goes through the window's diagram in one call.
enum SelectionBarAction: Hashable {
  /// Makes the one selected box the kind or shape.
  case kind(ShapePreset)

  /// Gives every selected shape and arrow the status, or none.
  case status(BadgePreset?)

  /// Adds a note on the one selected shape or arrow, as Insert ▸ Note does.
  case addNote

  /// Arms an arrow from the one selected shape.
  case connect

  /// Deletes the selection, as the Delete key does.
  case delete

  /// The bar's buttons after its two menus, in order.
  static let buttons: [Self] = [.addNote, .connect, .delete]

  /// The Status menu's symbol.
  static let statusSymbol = "circle.lefthalf.filled"

  /// The control's tooltip.
  var help: String {
    switch self {
    case .kind:
      "Kind"
    case .status:
      "Status"
    case .addNote:
      "Add a note"
    case .connect:
      "Connect"
    case .delete:
      "Delete"
    }
  }

  /// The button's symbol; none for a menu's item.
  var symbolName: String? {
    switch self {
    case .kind, .status:
      nil
    case .addNote:
      "note.text.badge.plus"
    case .connect:
      InsertItem.connect.symbolName
    case .delete:
      "trash"
    }
  }

  /// Carries the action out on the window's diagram, holding the canvas where it is first. Add a
  /// note is Insert ▸ Note's own; Connect arms an arrow at the slop a press is given at the
  /// canvas's zoom. Kind, Status and Connect are ignored unless the bar offers them and can be
  /// used; Add a note and Delete wait while the window is busy, as their menu twins do.
  @MainActor
  func perform(
    in live: LiveDiagram,
    zoom: CanvasZoom?,
  ) {
    zoom?.holdForChange()
    switch self {
    case let .kind(kind):
      live.changeKind(to: kind)
    case let .status(status):
      live.changeStatus(to: status)
    case .addNote:
      InsertItem.note.perform(in: live, zoom: zoom)
    case .connect:
      live.armLink(slop: zoom?.pressSlop ?? 3)
    case .delete:
      live.delete()
    }
  }
}
