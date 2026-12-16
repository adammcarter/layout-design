import AppKit
@testable import CanvasView

extension SceneDrawingView {
  /// Draws the view once, as the screen's next frame would: its top-left corner, into a picture
  /// nobody looks at, with no layout pass first, so nothing but the drawing itself is touched.
  func drawFrame() {
    let corner = NSRect(x: 0, y: 0, width: 1, height: 1)
    guard
      let picture = bitmapImageRepForCachingDisplay(in: corner),
      let context = NSGraphicsContext(bitmapImageRep: picture)
    else {
      return
    }

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    draw(corner)
    NSGraphicsContext.restoreGraphicsState()
  }
}
