import AppKit
import CanvasRender
import CoreBehaviour

/// The canvas behind the drawing while there is a grid: a view of the scroll view's own, beneath
/// its clip view and over the whole of it, under the window's bars too, that never scrolls. It
/// paints the canvas colour and the grid's dots for what the clip view shows, in the same scene
/// coordinates as the dots the drawing paints, so the two meet in step at the drawing's edge. The
/// scroll view marks the whole of it for drawing again whenever what it shows could change. It
/// never takes a click.
class GridBackdropView: NSView {
  override var isFlipped: Bool {
    true
  }

  override var isOpaque: Bool {
    true
  }

  override func hitTest(_: NSPoint) -> NSView? {
    nil
  }

  override func viewDidChangeBackingProperties() {
    super.viewDidChangeBackingProperties()
    needsDisplay = true
  }

  override func draw(_ dirtyRect: NSRect) {
    guard let context = NSGraphicsContext.current?.cgContext else {
      return
    }

    paint(in: context, rect: dirtyRect)
  }

  /// Paints the canvas colour over the rectangle, in the view's own points, and the grid's dots
  /// over it, under the drawing as well as past it.
  func paint(
    in context: CGContext,
    rect: CGRect,
  ) {
    guard let drawing = (superview as? CanvasScrollView)?.drawing else {
      return
    }

    let painter = drawing.livePainter(for: [])
    context.setFillColor(painter.canvasColor)
    context.fill(rect)

    // A point of this view, scaled and shifted, is the drawing's point over it; that plus the
    // area's origin is the scene's.
    let origin = drawing.convert(CGPoint.zero, from: self)
    let unit = drawing.convert(CGPoint(x: 1, y: 1), from: self)
    let scale = CGSize(width: unit.x - origin.x, height: unit.y - origin.y)
    guard drawing.grid != nil, scale.width > 0, scale.height > 0 else {
      return
    }

    let area = CanvasArea.rect(around: drawing.scene)
    let shift = CGPoint(x: origin.x + area.minX, y: origin.y + area.minY)
    context.saveGState()
    defer {
      context.restoreGState()
    }

    context.clip(to: rect)
    context.scaleBy(x: 1 / scale.width, y: 1 / scale.height)
    context.translateBy(x: -shift.x, y: -shift.y)
    let shown = CGRect(
      x: rect.minX * scale.width + shift.x,
      y: rect.minY * scale.height + shift.y,
      width: rect.width * scale.width,
      height: rect.height * scale.height,
    )
    painter.paintGrid(across: shown, in: context)
  }
}
