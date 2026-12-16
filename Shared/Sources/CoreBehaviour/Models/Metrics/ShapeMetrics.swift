import CoreDiagram
import CoreGeometry
import CoreLayout

/// Every number a shape's layout uses.
enum ShapeMetrics {
  static let padding = 12.0
  static let iconSide = 22.0
  static let iconGap = 10.0
  static let textGap = 2.0
  /// The width of the blank line an empty text keeps, about a short word's.
  static let blankLineWidth = 40.0
  /// The widest a box's title is drawn on one line, less an icon's room in a rectangle with
  /// one; a wider one wraps onto two lines at most,
  /// the second ending in an ellipsis when the title is longer still.
  static let titleWrapWidth = 136.0
  static let titleLineLimit = 2

  static let rectangleWidths = (minimum: 120.0, maximum: 320.0)
  static let rectangleHeight = 44.0
  static let rectangleHeightWithSubtitle = 60.0
  static let ellipseTextFactor = 1.42
  static let ellipseWidths = (minimum: 120.0, maximum: 320.0)
  static let ellipseHeight = 64.0
  static let diamondTextFactor = 2.0
  static let diamondWidths = (minimum: 140.0, maximum: 360.0)
  static let diamondHeight = 88.0
  static let roundFormExtraWidth = 24.0
  static let emptyFrameSize = Size(width: 200, height: 114)

  static let framePadding = 16.0
  static let frameExtraTop = 24.0
  /// The room a frame keeps round the shapes inside it, its title's room on top: the one
  /// rule for a frame's rectangle, whether the frame is wrapped or arranged.
  static let framePaddings = ArrangementPadding(
    top: framePadding + frameExtraTop,
    left: framePadding,
    bottom: framePadding,
    right: framePadding,
  )
  static let frameTitleOffset = 10.0
  static let frameTitlePadding = (horizontal: 8.0, vertical: 3.0)

  static let badgePadding = (horizontal: 6.0, vertical: 2.0)
  static let badgeRise = 13.0
  static let badgeInset = 8.0

  static let parkingDrop = 40.0
  static let parkingGap = 24.0

  /// The size a shape is drawn at: its stored size, or the size its form gives its text.
  static func size(
    of shape: DiagramShape,
    measurer: some TextMeasuring,
  ) -> Size {
    if let size = shape.size {
      return size
    }

    let title = measure(shape.title, role: .title, measurer: measurer)
    let subtitle = measure(shape.subtitle, role: .subtitle, measurer: measurer)
    let isWrapped = wrapsTitle(of: shape, measurer: measurer)
    let titleLineCount = titleLines(of: shape, measurer: measurer).count
    let textWidth = max(isWrapped ? titleTextWidth(of: shape) : title.width, subtitle.width)
    let wrappedHeight = Double(max(titleLineCount - 1, 0)) * (title.height + textGap)

    switch shape.form {
    case .rectangle:
      let iconRoom = shape.icon == nil ? 0 : iconSide + iconGap
      let height = shape.subtitle.isEmpty ? rectangleHeight : rectangleHeightWithSubtitle
      return Size(
        width: clamp(padding + iconRoom + textWidth + padding, within: rectangleWidths),
        height: height + wrappedHeight,
      )
    case .ellipse:
      return Size(
        width: clamp(textWidth * ellipseTextFactor + roundFormExtraWidth, within: ellipseWidths),
        height: ellipseHeight + wrappedHeight,
      )
    case .diamond:
      return Size(
        width: clamp(textWidth * diamondTextFactor + roundFormExtraWidth, within: diamondWidths),
        height: diamondHeight + wrappedHeight,
      )
    case .textOnly:
      return Size(
        width: textWidth,
        height: stackHeight(of: [title, subtitle].filter { $0.height > 0 }),
      )
    case .frame:
      return emptyFrameSize
    }
  }

  /// The lines a shape's title is drawn on: one, whole, unless the shape is a box with no
  /// stored size and the title is wider than the room it has; then it wraps onto two lines at
  /// most, each within the room the box gives its title.
  static func titleLines(
    of shape: DiagramShape,
    measurer: some TextMeasuring,
  ) -> [String] {
    guard wrapsTitle(of: shape, measurer: measurer) else {
      return [shape.title]
    }

    return measurer.lines(
      of: shape.title,
      role: .title,
      width: titleTextWidth(of: shape),
      maximumCount: titleLineLimit,
    )
  }

  /// The height of text lines stacked with the gap between them.
  static func stackHeight(of sizes: [Size]) -> Double {
    let lines = sizes.map(\.height).reduce(0, +)
    let gaps = textGap * Double(max(sizes.count - 1, 0))
    return lines + gaps
  }

  /// A frame wrapped around the shapes inside it, with room above for its title.
  static func frame(wrapping contents: Rect) -> Rect {
    Rect(
      x: contents.minX - framePaddings.left,
      y: contents.minY - framePaddings.top,
      width: contents.size.width + framePaddings.left + framePaddings.right,
      height: contents.size.height + framePaddings.top + framePaddings.bottom,
    )
  }

  static func iconFrame(in frame: Rect) -> Rect {
    Rect(
      x: frame.minX + padding,
      y: frame.center.y - iconSide / 2,
      width: iconSide,
      height: iconSide,
    )
  }

  /// A frame title's text, inside a label whose corner sits right of and above the frame's.
  static func frameTitleFrame(
    on frame: Rect,
    textSize: Size,
  ) -> Rect {
    Rect(
      origin: Point(
        x: frame.minX + frameTitleOffset + frameTitlePadding.horizontal,
        y: frame.minY - frameTitleOffset + frameTitlePadding.vertical,
      ),
      size: textSize,
    )
  }

  /// A badge, padding included, rising above the shape's top edge near its right edge.
  static func badgeFrame(
    on frame: Rect,
    textSize: Size,
  ) -> Rect {
    let width = textSize.width + badgePadding.horizontal * 2
    return Rect(
      x: frame.maxX - badgeInset - width,
      y: frame.minY - badgeRise,
      width: width,
      height: textSize.height + badgePadding.vertical * 2,
    )
  }

  /// A badge's size, padding included.
  static func badgeSize(textSize: Size) -> Size {
    Size(
      width: textSize.width + badgePadding.horizontal * 2,
      height: textSize.height + badgePadding.vertical * 2,
    )
  }

  /// Whether the shape's title wraps: a box's with no stored size, wider than the room a
  /// wrapped title has, so no box is ever wider than a wrapped one because of its title.
  private static func wrapsTitle(
    of shape: DiagramShape,
    measurer: some TextMeasuring,
  ) -> Bool {
    let isWrappingForm = shape.form == .rectangle || shape.form == .ellipse
      || shape.form == .diamond
    return shape.size == nil && isWrappingForm
      && measure(shape.title, role: .title, measurer: measurer).width > titleTextWidth(of: shape)
  }

  /// The room a title has before it wraps: the wrap width, less the icon's room in a
  /// rectangle, so a rectangle whose title wraps is as wide with an icon as without.
  private static func titleTextWidth(of shape: DiagramShape) -> Double {
    shape.form == .rectangle && shape.icon != nil
      ? titleWrapWidth - iconSide - iconGap
      : titleWrapWidth
  }

  private static func measure(
    _ text: String,
    role: TextRole,
    measurer: some TextMeasuring,
  ) -> Size {
    text.isEmpty ? .zero : measurer.size(of: text, role: role)
  }

  private static func clamp(
    _ value: Double,
    within limits: (minimum: Double, maximum: Double),
  ) -> Double {
    min(max(value, limits.minimum), limits.maximum)
  }
}
