import AppKit

extension CanvasScrollView {
  /// Lays the backdrop behind everything else the scroll view holds, over the whole of it, and
  /// marks it whole for drawing, while there is a grid, with the scroll view's own background
  /// off; takes it away and draws that background again while there is none.
  func fitBackdrop() {
    guard grid != nil else {
      if backdrop.superview != nil {
        backdrop.removeFromSuperview()
      }
      if !drawsBackground {
        drawsBackground = true
      }
      return
    }

    if drawsBackground {
      drawsBackground = false
    }
    if subviews.first !== backdrop {
      addSubview(backdrop, positioned: .below, relativeTo: nil)
    }
    if backdrop.frame != bounds {
      backdrop.frame = bounds
    }
    backdrop.needsDisplay = true
  }

  /// Marks the whole backdrop for drawing again, when there is one: what it shows may have moved.
  func markBackdrop() {
    if backdrop.superview === self {
      backdrop.needsDisplay = true
    }
  }
}
