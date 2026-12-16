import CoreDiagram
import CoreGeometry

extension SceneShape {
  /// Lays the shape out inside its frame: icon, texts, badge, and the outline as drawn.
  init(
    laying shape: DiagramShape,
    in frame: Rect,
    isResizable: Bool,
    measurer: some TextMeasuring,
  ) {
    let isFrame = shape.form == .frame
    let icon = isFrame ? nil : shape.icon.map { icon in
      SceneIcon(
        icon: icon,
        color: DrawingRules.iconColor(for: shape),
        frame: ShapeMetrics.iconFrame(in: frame),
      )
    }
    let texts = isFrame
      ? Self.frameTitle(of: shape, on: frame, measurer: measurer)
      : Self.texts(of: shape, in: frame, hasIcon: icon != nil, measurer: measurer)

    self.init(
      id: shape.id,
      form: shape.form,
      frame: frame,
      cornerRadius: shape.cornerRadius,
      fill: shape.fill,
      outline: DrawingRules.outline(for: shape),
      hasBase: shape.form != .frame && shape.form != .textOnly,
      icon: icon,
      texts: texts,
      badge: shape.badge.map { badge in
        Self.badge(badge, on: frame, measurer: measurer)
      },
      isResizable: isResizable,
    )
  }

  /// The title's lines and, when there is one, the subtitle, stacked and centred vertically;
  /// left of centre after an icon, centred without one, each cut to the room inside the
  /// padding. An empty title draws nothing but keeps its line, so the subtitle stays where it
  /// was.
  private static func texts(
    of shape: DiagramShape,
    in frame: Rect,
    hasIcon: Bool,
    measurer: some TextMeasuring,
  ) -> [SceneText] {
    let titles = ShapeMetrics.titleLines(of: shape, measurer: measurer).map { line in
      (line, TextRole.title)
    }
    let lines = titles + [(shape.subtitle, TextRole.subtitle)].filter {
      !$0.0.isEmpty
    }
    let sizes = lines.map { line in
      measurer.size(of: line.0, role: line.1)
    }
    let padding = shape.form == .textOnly ? 0 : ShapeMetrics.padding
    let iconRight = ShapeMetrics.iconFrame(in: frame).maxX
    let left = hasIcon ? iconRight + ShapeMetrics.iconGap : frame.minX + padding
    let room = max(frame.maxX - padding - left, 0)

    var top = frame.center.y - ShapeMetrics.stackHeight(of: sizes) / 2
    var texts: [SceneText] = []
    for ((text, role), size) in zip(lines, sizes) {
      defer {
        top += size.height + ShapeMetrics.textGap
      }
      guard !text.isEmpty else {
        continue
      }

      let width = min(size.width, room)
      texts.append(
        SceneText(
          text: text,
          role: role,
          frame: Rect(
            x: hasIcon ? left : frame.center.x - width / 2,
            y: top,
            width: width,
            height: size.height,
          ),
          isCentered: !hasIcon,
          isStruckThrough: role == .title && DrawingRules.isTitleStruckThrough(shape),
        ),
      )
    }
    return texts
  }

  /// A frame's title, in a label above its top-left corner; an empty one keeps a blank line
  /// a short word wide, so its label is still drawn.
  private static func frameTitle(
    of shape: DiagramShape,
    on frame: Rect,
    measurer: some TextMeasuring,
  ) -> [SceneText] {
    let size = measurer.size(of: shape.title, role: .frameTitle)

    return [
      SceneText(
        text: shape.title,
        role: .frameTitle,
        frame: ShapeMetrics.frameTitleFrame(
          on: frame,
          textSize: shape.title.isEmpty
            ? Size(width: ShapeMetrics.blankLineWidth, height: size.height)
            : size,
        ),
        isCentered: false,
        isStruckThrough: DrawingRules.isTitleStruckThrough(shape),
      ),
    ]
  }

  private static func badge(
    _ badge: DiagramBadge,
    on frame: Rect,
    measurer: some TextMeasuring,
  ) -> SceneBadge {
    SceneBadge(
      text: badge.text,
      color: badge.color,
      frame: ShapeMetrics.badgeFrame(
        on: frame,
        textSize: measurer.size(of: badge.text, role: .badge),
      ),
    )
  }
}
