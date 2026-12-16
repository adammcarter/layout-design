import CoreBehaviour
import CoreGraphics

extension ScenePainter {
  static let noteCornerRadius = 6.0
  static let pinDotRadius = 3.5

  /// How far a note card's shadow drops below it, in points on screen.
  static let noteShadowDrop = 1.5

  /// How soft a note card's shadow is: Core Graphics' blur, in points on screen.
  static let noteShadowBlur = 3.0

  /// A note's pin: a dashed line from the card, ending in a dot on the item.
  func paintPin(
    _ pin: ScenePin,
    in context: CGContext,
  ) {
    context.saveGState()
    defer {
      context.restoreGState()
    }

    context.setStrokeColor(palette.notePin)
    context.setFillColor(palette.notePin)

    context.saveGState()
    context.move(to: pin.start.cgPoint)
    context.addLine(to: pin.end.cgPoint)
    context.setLineWidth(1.25)
    context.setLineCap(.round)
    context.setLineDash(phase: 0, lengths: [3, 3])
    context.strokePath()
    context.restoreGState()

    let radius = Self.pinDotRadius
    context.fillEllipse(
      in: CGRect(
        x: pin.end.x - radius,
        y: pin.end.y - radius,
        width: radius * 2,
        height: radius * 2,
      ),
    )
  }

  /// A note's card: paper with a soft shadow under it, and the note's text.
  func paintCard(
    of note: SceneNote,
    in context: CGContext,
  ) {
    // A shadow is set in device pixels, whatever the context's scale or direction.
    let device = context.userSpaceToDeviceSpaceTransform
    let scale = hypot(device.a, device.c)

    context.saveGState()
    context.setShadow(
      offset: CGSize(width: 0, height: -Self.noteShadowDrop * scale),
      blur: Self.noteShadowBlur * scale,
      color: CGColor(gray: 0, alpha: 0.1),
    )
    context.addPath(
      Self.path(of: .rectangle, in: note.frame.cgRect, cornerRadius: Self.noteCornerRadius),
    )
    context.setFillColor(palette.notePaper)
    context.fillPath()
    context.restoreGState()

    for text in note.texts {
      paintText(text, in: context)
    }
  }
}
