import CoreBehaviour
import CoreGraphics

extension ScenePainter {
  /// How far a selected shape's dot stands out from its side, in points on screen: six times
  /// the press's slop of 3 points, the distance the session finds the dot at.
  static let linkDotDistance = 18.0

  /// How wide a selected shape's dot is, in points on screen.
  static let linkDotDiameter = 10.0

  /// How thick the outline of a selected shape's dot is, in points on screen.
  static let linkDotOutline = 1.5

  /// The dot of the one selected shape: a circle its distance out from its side, filled with
  /// the accent colour and outlined in the canvas colour just inside its edge, its size, place
  /// and outline the same on screen at any zoom.
  func paintLinkDot(
    _ dot: SceneLinkDot,
    in context: CGContext,
  ) {
    let centre = dot.centre(outBy: Self.linkDotDistance / zoom)
    let diameter = Self.linkDotDiameter / zoom
    let width = Self.linkDotOutline / zoom
    let rect = CGRect(
      x: centre.x - diameter / 2,
      y: centre.y - diameter / 2,
      width: diameter,
      height: diameter,
    )

    context.saveGState()
    context.setFillColor(accent ?? palette.selection)
    context.fillEllipse(in: rect)
    context.setStrokeColor(canvasColor)
    context.setLineWidth(width)
    context.strokeEllipse(in: rect.insetBy(dx: width / 2, dy: width / 2))
    context.restoreGState()
  }
}
