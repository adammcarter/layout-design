import CoreBehaviour
import CoreDiagram
import CoreGraphics
import SwiftUI

extension ScenePainter {
  /// The base, the fill and the outline; a text-only shape has none of them. A fill or an
  /// outline that saves no colour is drawn in the app's own.
  func paintBody(
    of shape: SceneShape,
    in context: CGContext,
  ) {
    guard shape.form != .textOnly else {
      return
    }

    let frame = shape.frame.cgRect
    let path = Self.path(of: shape.form, in: frame, cornerRadius: shape.cornerRadius)
    if shape.hasBase {
      fill(path, with: canvasColor, in: context)
    }
    fill(path, with: shape.fill?.cgColor ?? palette.fill(of: shape.form), in: context)
    stroke(shape.outline, of: shape, in: context)
  }

  /// A frame title's label: a capsule of the canvas colour behind the text, with no outline.
  func paintLabel(
    under text: SceneText,
    in context: CGContext,
  ) {
    let label = text.frame.cgRect.insetBy(dx: -8, dy: -3)
    fill(Self.capsule(in: label), with: canvasColor, in: context)
  }

  /// A badge: a capsule in its colour with its text centred in white.
  func paintBadge(
    _ badge: SceneBadge,
    in context: CGContext,
  ) {
    fill(Self.capsule(in: badge.frame.cgRect), with: badge.color.cgColor, in: context)
    paintText(
      SceneText(
        text: badge.text,
        role: .badge,
        frame: badge.frame,
        isCentered: true,
        isStruckThrough: false,
      ),
      in: context,
    )
  }

  static func path(
    of form: ShapeForm,
    in rect: CGRect,
    cornerRadius: Double,
  ) -> CGPath {
    switch form {
    case .ellipse:
      return CGPath(ellipseIn: rect, transform: nil)
    case .diamond:
      let path = CGMutablePath()
      path.addLines(between: [
        CGPoint(x: rect.midX, y: rect.minY),
        CGPoint(x: rect.maxX, y: rect.midY),
        CGPoint(x: rect.midX, y: rect.maxY),
        CGPoint(x: rect.minX, y: rect.midY),
      ])
      path.closeSubpath()
      return path
    case .rectangle,
         .frame,
         .textOnly:
      return RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        .path(in: rect)
        .cgPath
    }
  }

  private static func capsule(in rect: CGRect) -> CGPath {
    Capsule(style: .continuous).path(in: rect).cgPath
  }

  /// Sets the context up to stroke a solid, dashed or dotted line.
  static func apply(
    _ pattern: LinePattern,
    to context: CGContext,
  ) {
    switch pattern {
    case .solid:
      context.setLineCap(.butt)
    case .dashed:
      context.setLineCap(.butt)
      context.setLineDash(phase: 0, lengths: [4, 3])
    case .dotted:
      context.setLineCap(.round)
      context.setLineDash(phase: 0, lengths: [1.5, 4.5])
    }
  }

  func fill(
    _ path: CGPath,
    with color: CGColor,
    in context: CGContext,
  ) {
    context.saveGState()
    context.addPath(path)
    context.setFillColor(color)
    context.fillPath()
    context.restoreGState()
  }

  /// The outline, drawn inside the frame: the path is inset by half the line's width.
  private func stroke(
    _ outline: DiagramStroke,
    of shape: SceneShape,
    in context: CGContext,
  ) {
    guard outline.width > 0 else {
      return
    }

    let half = outline.width / 2
    context.saveGState()
    context.addPath(
      Self.path(
        of: shape.form,
        in: shape.frame.cgRect.insetBy(dx: half, dy: half),
        cornerRadius: max(shape.cornerRadius - half, 0),
      ),
    )
    context.setStrokeColor(outline.color?.cgColor ?? palette.outline(of: shape.form))
    context.setLineWidth(outline.width)
    Self.apply(outline.pattern, to: context)
    context.strokePath()
    context.restoreGState()
  }
}
