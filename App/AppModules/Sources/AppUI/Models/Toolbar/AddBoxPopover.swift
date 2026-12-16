import CanvasView
import Observation

/// Whether a window's "Add a Box" popover is showing: the one piece of window state the
/// toolbar's Box button toggles, Insert ▸ Box ▸ Choose Kind… sets for the front window, and
/// choosing a kind clears. Never saved.
@MainActor
@Observable
final class AddBoxPopover {
  /// Whether the popover is showing.
  var isShowing = false

  /// Shows the popover if hidden, hides it if showing: the Box button.
  func toggle() {
    isShowing.toggle()
  }

  /// Shows the popover when something can be inserted in the window's diagram: Choose Kind….
  func open(for live: LiveDiagram?) {
    if BoxMenuEntry.chooseKind.isEnabled(in: live) {
      isShowing = true
    }
  }

  /// Closes the popover and inserts the kind as the Insert menu does, around the middle of
  /// what the zoom's canvas shows. With nothing that can be inserted it only closes.
  func choose(
    _ item: InsertItem,
    in live: LiveDiagram?,
    zoom: CanvasZoom?,
  ) {
    isShowing = false
    if let live {
      item.perform(in: live, zoom: zoom)
    }
  }
}
