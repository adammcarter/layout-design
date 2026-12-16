import CoreBehaviour
import CoreGraphics

extension ScenePainter {
  /// How thick a drag's guide is, in points on screen.
  static let guideWidth = 1.0

  /// A drag's guide: a straight line in the guide colour, the same thickness on screen at any
  /// zoom.
  func paintGuide(
    _ guide: SceneGuide,
    in context: CGContext,
  ) {
    context.saveGState()
    context.setStrokeColor(palette.guide)
    context.setLineWidth(Self.guideWidth / zoom)
    context.move(to: CGPoint(x: guide.start.x, y: guide.start.y))
    context.addLine(to: CGPoint(x: guide.end.x, y: guide.end.y))
    context.strokePath()
    context.restoreGState()
  }
}
