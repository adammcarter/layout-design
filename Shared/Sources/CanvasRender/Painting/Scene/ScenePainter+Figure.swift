import CoreBehaviour
import CoreGeometry
import CoreGraphics

extension ScenePainter {
  static let figureCornerRadius = 10.0

  /// How thick the card's outline is, drawn just inside its edge.
  static let figureOutlineWidth = 1.0

  /// A figure's card: the canvas colour with a hairline round it inside its edge, no shadow and no
  /// stripe; its title in the strip on top; and in its picture area the picture handed in, a
  /// message, or nothing while pending.
  func paintFigure(
    _ figure: SceneFigure,
    picture: FigurePicture?,
    in context: CGContext,
  ) {
    let inset = Self.figureOutlineWidth / 2
    let card = Self.path(
      of: .rectangle,
      in: figure.frame.cgRect.insetBy(dx: inset, dy: inset),
      cornerRadius: Self.figureCornerRadius - inset,
    )
    context.saveGState()
    context.addPath(card)
    context.setFillColor(canvasColor)
    context.fillPath()
    context.addPath(card)
    context.setStrokeColor(palette.outline(of: .rectangle))
    context.setLineWidth(Self.figureOutlineWidth)
    context.strokePath()
    context.restoreGState()

    if let title = figure.title {
      paintText(title, in: context)
    }

    switch picture?.content ?? .pending {
    case let .drawn(page):
      if let page = page.page {
        paintPage(page, in: figure.pictureFrame.cgRect, context: context)
      }
    case let .failed(message):
      paintMessage(message, in: figure.pictureFrame, context: context)
    case .pending:
      break
    }
  }

  /// The ring round a selected figure's card, by the same rules as a shape's.
  func paintSelection(
    of figure: SceneFigure,
    in context: CGContext,
  ) {
    paintRing(
      form: .rectangle,
      frame: figure.frame.cgRect,
      cornerRadius: Self.figureCornerRadius,
      in: context,
    )
  }

  /// The page drawn as vectors, its crop box fitted whole in the area and centred, its top at the
  /// top, nothing outside the area.
  private func paintPage(
    _ page: CGPDFPage,
    in area: CGRect,
    context: CGContext,
  ) {
    let box = page.getBoxRect(.cropBox)
    guard box.width > 0, box.height > 0, area.width > 0, area.height > 0 else {
      return
    }

    let scale = min(area.width / box.width, area.height / box.height)
    let width = box.width * scale
    let height = box.height * scale

    context.saveGState()
    defer {
      context.restoreGState()
    }

    context.clip(to: area)
    context.translateBy(x: area.midX - width / 2, y: area.midY + height / 2)
    context.scaleBy(x: scale, y: -scale)
    context.translateBy(x: -box.minX, y: -box.minY)
    context.drawPDFPage(page)
  }

  /// The message in the secondary text style, centred in the area: wrapped to its width, as many
  /// lines as fit its height, the last cut with an ellipsis when there is more.
  private func paintMessage(
    _ message: String,
    in area: Rect,
    context: CGContext,
  ) {
    let lineHeight = TextStyle.lineHeight(of: .subtitle)
    let room = Int((area.size.height / lineHeight).rounded(.down))
    let lines = TextStyle.wrappedLines(
      of: message,
      role: .subtitle,
      width: area.size.width,
      maximumCount: room,
    )
    let top = area.center.y - Double(lines.count) * lineHeight / 2

    context.saveGState()
    defer {
      context.restoreGState()
    }

    context.clip(to: area.cgRect)
    for (index, line) in lines.enumerated() {
      paintText(
        SceneText(
          text: line,
          role: .subtitle,
          frame: Rect(
            x: area.minX,
            y: top + Double(index) * lineHeight,
            width: area.size.width,
            height: lineHeight,
          ),
          isCentered: true,
          isStruckThrough: false,
        ),
        in: context,
      )
    }
  }
}
