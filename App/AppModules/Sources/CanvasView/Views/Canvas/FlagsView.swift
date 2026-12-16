import AppKit

/// Paints the agents' flags over everything the drawing shows: over its own painting, the items
/// a change is taking away (`LeavingItemsView`) and a redraw (`RedrawView`). The drawing's
/// topmost view, laid over the drawing and wherever else a flag stands; clear but for the flags,
/// redrawn only where a flag was or is, and it never takes a click.
final class FlagsView: NSView {
  override var isFlipped: Bool {
    true
  }

  override func hitTest(_: NSPoint) -> NSView? {
    nil
  }

  override func viewDidChangeEffectiveAppearance() {
    super.viewDidChangeEffectiveAppearance()
    needsDisplay = true
  }

  override func draw(_: NSRect) {
    guard
      let drawing = superview as? SceneDrawingView,
      let context = NSGraphicsContext.current?.cgContext
    else {
      return
    }

    context.saveGState()
    defer {
      context.restoreGState()
    }

    context.translateBy(x: -frame.minX, y: -frame.minY)
    drawing.paintFlags(in: context)
  }
}
