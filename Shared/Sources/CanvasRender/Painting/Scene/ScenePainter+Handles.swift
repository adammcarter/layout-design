import CoreBehaviour
import CoreGraphics

extension ScenePainter {
  /// How long a resize handle's side is, in points on screen.
  static let handleSide = 8.0

  /// How thick a resize handle's outline is, in points on screen.
  static let handleWidth = 1.0

  /// A resize handle: a square centred on its point, filled with the canvas colour and
  /// outlined in the accent colour just inside its edge, its side and outline the same on
  /// screen at any zoom.
  func paintHandle(
    _ handle: SceneHandle,
    in context: CGContext,
  ) {
    let side = Self.handleSide / zoom
    let width = Self.handleWidth / zoom
    let rect = CGRect(
      x: handle.point.x - side / 2,
      y: handle.point.y - side / 2,
      width: side,
      height: side,
    )

    context.saveGState()
    context.setFillColor(canvasColor)
    context.fill(rect)
    context.setStrokeColor(accent ?? palette.selection)
    context.setLineWidth(width)
    context.stroke(rect.insetBy(dx: width / 2, dy: width / 2))
    context.restoreGState()
  }
}
