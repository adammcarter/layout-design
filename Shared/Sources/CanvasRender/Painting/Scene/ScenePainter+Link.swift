import CoreBehaviour
import CoreGraphics

extension ScenePainter {
  /// How thick the line of an arrow being drawn is, in points on screen.
  static let linkWidth = 1.5

  /// How long the head of an arrow being drawn is, from its point to its back, in points on
  /// screen; the same as a connector's head at actual size.
  static let linkHeadLength = 8.0

  /// How far each back corner of the head of an arrow being drawn stands from the line, in
  /// points on screen; the same as a connector's head at actual size.
  static let linkHeadHalfWidth = 3.5

  /// The line of an arrow being drawn, from the dot's centre to the pointer, in the accent
  /// colour, with a filled head whose point is at the pointer; its width and head the same on
  /// screen at any zoom.
  func paintLink(
    _ link: SceneLink,
    in context: CGContext,
  ) {
    let start = CGPoint(x: link.start.x, y: link.start.y)
    let tip = CGPoint(x: link.end.x, y: link.end.y)
    let length = hypot(tip.x - start.x, tip.y - start.y)
    let color = accent ?? palette.selection

    context.saveGState()
    defer {
      context.restoreGState()
    }

    context.setStrokeColor(color)
    context.setFillColor(color)
    guard length > 0 else {
      return
    }

    let forward = CGPoint(x: (tip.x - start.x) / length, y: (tip.y - start.y) / length)
    let headLength = min(Self.linkHeadLength / zoom, length)
    let halfWidth = Self.linkHeadHalfWidth / zoom
    let back = CGPoint(x: tip.x - forward.x * headLength, y: tip.y - forward.y * headLength)

    context.setLineWidth(Self.linkWidth / zoom)
    context.move(to: start)
    context.addLine(to: back)
    context.strokePath()

    context.addLines(between: [
      CGPoint(x: back.x + forward.y * halfWidth, y: back.y - forward.x * halfWidth),
      tip,
      CGPoint(x: back.x - forward.y * halfWidth, y: back.y + forward.x * halfWidth),
    ])
    context.closePath()
    context.fillPath()
  }
}
