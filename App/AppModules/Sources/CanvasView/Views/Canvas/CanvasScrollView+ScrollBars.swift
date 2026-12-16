import AppKit

extension CanvasScrollView {
  /// How much bigger than the room a drawing must be, in points on screen, for its axis to
  /// have a scroll bar: one fitted to the room is the room's size give or take rounding.
  private static let barSlack: CGFloat = 0.5

  /// Gives an axis a scroll bar only where the drawing, at its zoom, is bigger than the room.
  /// AppKit scrolls over a range wider than the drawing on every axis, so on its own it would
  /// show bars that take room (the always-shown kind) on both axes even when the whole drawing
  /// fits; the person can still move a drawing that fits. Overlay bars take no room and show
  /// only while it moves, so they stay on both axes. The room is the view less the window's
  /// bars and never less a scroll bar, so a bar coming or going cannot change the answer.
  func showBarsWhereDrawingIsBigger() {
    guard scrollerStyle == .legacy else {
      showBars(across: true, down: true)
      return
    }

    let room = room
    let shown = drawing.frame.size
    showBars(
      across: shown.width * magnification > room.width + Self.barSlack,
      down: shown.height * magnification > room.height + Self.barSlack,
    )
  }

  private func showBars(
    across: Bool,
    down: Bool,
  ) {
    if hasHorizontalScroller != across {
      hasHorizontalScroller = across
    }
    if hasVerticalScroller != down {
      hasVerticalScroller = down
    }
  }
}
