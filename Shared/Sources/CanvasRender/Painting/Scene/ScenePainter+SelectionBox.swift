import CoreBehaviour
import CoreGeometry
import CoreGraphics

extension ScenePainter {
  /// How much of the accent colour fills a selection box.
  static let selectionBoxOpacity = 0.12

  /// How thick a selection box's outline is, in points on screen.
  static let selectionBoxWidth = 1.0

  /// The selection box: filled with the accent colour at 12%, and outlined in it just inside
  /// its edge, the outline the same thickness on screen at any zoom.
  func paintSelectionBox(
    _ box: Rect,
    in context: CGContext,
  ) {
    let rect = box.cgRect
    let width = Self.selectionBoxWidth / zoom
    let color = accent ?? palette.selection

    context.saveGState()
    context.setFillColor(color)
    context.setAlpha(Self.selectionBoxOpacity)
    context.fill(rect)
    context.setAlpha(1)
    context.setStrokeColor(color)
    context.setLineWidth(width)
    context.stroke(rect.insetBy(dx: width / 2, dy: width / 2))
    context.restoreGState()
  }
}
