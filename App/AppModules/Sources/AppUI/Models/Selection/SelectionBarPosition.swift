import CoreGraphics

/// Where the selection bar sits in the window's content: at the bottom, its bottom level with
/// the zoom pill's, in the middle of the window, unless that would bring it within `pillGap` of
/// the pill, when it moves right just enough; and never past `margin` from the window's sides.
/// It knows nothing of what is selected or where that is drawn.
enum SelectionBarPosition {
  /// The room the bar keeps from the zoom pill.
  static let pillGap: CGFloat = 12

  /// The room the bar keeps from the window's sides.
  static let margin: CGFloat = 8

  /// The bar's frame in a window of the size, with the zoom pill's frame, all in the window's
  /// points from its top-left corner.
  static func frame(
    in window: CGSize,
    pill: CGRect,
    bar: CGSize,
  ) -> CGRect {
    let centred = (window.width - bar.width) / 2
    let clearOfPill = max(centred, pill.maxX + pillGap)
    let inWindow = max(min(clearOfPill, window.width - margin - bar.width), margin)
    return CGRect(x: inWindow, y: pill.maxY - bar.height, width: bar.width, height: bar.height)
  }
}
