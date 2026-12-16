import CoreBehaviour
import CoreGraphics
import CoreText

extension ScenePainter {
  /// One line of text in its frame: cut short with an ellipsis when it is too wide, centred
  /// or left-aligned, centred vertically, and struck through when asked.
  func paintText(
    _ text: SceneText,
    in context: CGContext,
  ) {
    guard let line = Self.fittedLine(for: text, color: palette.textColor(for: text.role)) else {
      return
    }

    let font = TextStyle.font(for: text.role)
    let width = TextStyle.width(of: line)
    let origin = Self.lineOrigin(of: text, width: width)
    let baseline = origin.y + CTFontGetAscent(font)

    context.saveGState()
    defer {
      context.restoreGState()
    }

    context.textMatrix = CGAffineTransform(scaleX: 1, y: -1)
    context.textPosition = CGPoint(x: origin.x, y: baseline)
    CTLineDraw(line, context)

    if text.isStruckThrough {
      let middle = baseline - CTFontGetXHeight(font) / 2
      context.setStrokeColor(palette.textColor(for: text.role))
      context.setLineWidth(1)
      context.move(to: CGPoint(x: origin.x, y: middle))
      context.addLine(to: CGPoint(x: origin.x + width, y: middle))
      context.strokePath()
    }
  }

  /// Where the painter stands a caret before each character of the text, and one after the
  /// last: on the top of its line, as far along as the line puts that character, for every
  /// UTF-16 index; the text drawn whole.
  public static func caretPoints(in text: SceneText) -> [CGPoint] {
    let line = TextStyle.line(text.text, role: text.role, color: CGColor(gray: 0, alpha: 1))
    let origin = lineOrigin(of: text, width: TextStyle.width(of: line))
    return (0 ... text.text.utf16.count).map { index in
      CGPoint(x: origin.x + CTLineGetOffsetForStringIndex(line, index, nil), y: origin.y)
    }
  }

  /// The height of one line in the role's font, as the painter draws it.
  public static func lineHeight(of role: TextRole) -> Double {
    TextStyle.lineHeight(of: role)
  }

  /// Where a line of the given width starts in the text's frame: its left edge, about the
  /// frame's middle when the text is centred, and the top of the line, one line high about the
  /// frame's middle.
  private static func lineOrigin(
    of text: SceneText,
    width: Double,
  ) -> CGPoint {
    let frame = text.frame.cgRect
    return CGPoint(
      x: text.isCentered ? frame.midX - width / 2 : frame.minX,
      y: frame.midY - TextStyle.lineHeight(of: text.role) / 2,
    )
  }

  /// The line as drawn: whole when it fits its frame, else cut with an ellipsis at the end;
  /// nil when not even the ellipsis fits.
  private static func fittedLine(
    for text: SceneText,
    color: CGColor,
  ) -> CTLine? {
    let line = TextStyle.line(text.text, role: text.role, color: color)
    let room = text.frame.size.width
    guard TextStyle.width(of: line) > room + 0.5 else {
      return line
    }

    let ellipsis = TextStyle.line("\u{2026}", role: text.role, color: color)
    return CTLineCreateTruncatedLine(line, room, .end, ellipsis)
  }
}
