import CoreDiagram
import CoreGeometry
import CoreLayout

extension SceneConnector {
  /// Everything a connector draws that takes up room: its corners and heads as points, its
  /// label and its badge.
  var drawnFrames: [Rect] {
    let heads = [startHead, endHead].compactMap(\.self).flatMap { head in
      [head.tip, head.leftCorner, head.rightCorner]
    }
    let spots = (points + heads).map { point in
      Rect(origin: point, size: .zero)
    }

    return spots + [label?.frame, badge?.frame].compactMap(\.self)
  }

  /// Lays the connector out along its route between its two shapes: the line, the heads,
  /// the label and the badge.
  init(
    laying connector: DiagramConnector,
    along route: Route,
    from start: ShapeOutline,
    to end: ShapeOutline,
    measurer: some TextMeasuring,
  ) {
    let points = Self.meetingOutlines(route.points, from: start, to: end)
    let label = Self.label(of: connector, at: route.labelPoint, measurer: measurer)

    self.init(
      id: connector.id,
      points: points,
      line: DrawingRules.line(for: connector),
      startHead: connector.startHead.flatMap { head in
        Self.head(head, along: points.reversed())
      },
      endHead: connector.endHead.flatMap { head in
        Self.head(head, along: points)
      },
      label: label,
      badge: connector.badge.map { badge in
        Self.badge(badge, after: label, at: route.labelPoint, measurer: measurer)
      },
    )
    labelPoint = route.labelPoint
  }

  /// The room a connector's label takes, padding included; zero when it has none.
  static func labelSize(
    of connector: DiagramConnector,
    measurer: some TextMeasuring,
  ) -> Size {
    label(of: connector, at: .zero, measurer: measurer)?.frame.size ?? .zero
  }

  /// The route with each end moved along its own stretch onto its shape's outline, for the
  /// forms whose outline is not their frame.
  private static func meetingOutlines(
    _ points: [Point],
    from start: ShapeOutline,
    to end: ShapeOutline,
  ) -> [Point] {
    var points = points
    let last = points.count - 1
    points[0] = start.outlinePoint(for: points[0], runningTo: points[1])
    points[last] = end.outlinePoint(for: points[last], runningTo: points[last - 1])
    return points
  }

  /// A head whose tip is the last point, pointing the way the line arrives there; none
  /// when the line has no length to give it a direction.
  private static func head(
    _ head: ConnectorHead,
    along points: [Point],
  ) -> SceneHead? {
    guard
      let tip = points.last,
      let previous = points.last(where: { point in
        point != tip
      })
    else {
      return nil
    }

    let across = tip.x - previous.x
    let down = tip.y - previous.y
    let length = (across * across + down * down).squareRoot()
    let forward = Point(x: across / length, y: down / length)
    let back = Point(
      x: tip.x - forward.x * ConnectorMetrics.headLength,
      y: tip.y - forward.y * ConnectorMetrics.headLength,
    )
    let side = Point(
      x: forward.y * ConnectorMetrics.headHalfWidth,
      y: -forward.x * ConnectorMetrics.headHalfWidth,
    )

    return SceneHead(
      head: head,
      tip: tip,
      leftCorner: Point(x: back.x + side.x, y: back.y + side.y),
      rightCorner: Point(x: back.x - side.x, y: back.y - side.y),
    )
  }

  /// The label and, when there is one, the subtitle, stacked in a pill centred on the
  /// point, each cut to the widest a label may be; none when both are empty.
  private static func label(
    of connector: DiagramConnector,
    at point: Point,
    measurer: some TextMeasuring,
  ) -> SceneLabel? {
    let lines = [
      (connector.label, TextRole.connectorLabel),
      (connector.subtitle, TextRole.connectorSubtitle),
    ].filter { !$0.0.isEmpty }
    guard !lines.isEmpty else {
      return nil
    }

    let sizes = lines.map { line in
      let size = measurer.size(of: line.0, role: line.1)
      return Size(
        width: min(size.width, ConnectorMetrics.maximumLabelTextWidth),
        height: size.height,
      )
    }
    let width = sizes.map(\.width).max() ?? 0
    let height = ShapeMetrics.stackHeight(of: sizes)
    let padding = ConnectorMetrics.labelPadding
    let frame = Rect(
      x: point.x - width / 2 - padding.horizontal,
      y: point.y - height / 2 - padding.vertical,
      width: width + padding.horizontal * 2,
      height: height + padding.vertical * 2,
    )

    var top = frame.minY + padding.vertical
    let texts = zip(lines, sizes).map { line, size in
      defer {
        top += size.height + ShapeMetrics.textGap
      }

      return SceneText(
        text: line.0,
        role: line.1,
        frame: Rect(x: point.x - width / 2, y: top, width: width, height: size.height),
        isCentered: true,
        isStruckThrough: line.1 == .connectorLabel
          && DrawingRules.isLabelStruckThrough(connector),
      )
    }

    return SceneLabel(
      frame: frame,
      cornerRadius: min(frame.size.height / 2, ConnectorMetrics.labelCornerRadius),
      texts: texts,
    )
  }

  /// The badge right after the label, or centred on the point when there is no label.
  private static func badge(
    _ badge: DiagramBadge,
    after label: SceneLabel?,
    at point: Point,
    measurer: some TextMeasuring,
  ) -> SceneBadge {
    let size = ShapeMetrics.badgeSize(textSize: measurer.size(of: badge.text, role: .badge))
    let left = label.map { label in
      label.frame.maxX + ConnectorMetrics.badgeGap
    } ?? point.x - size.width / 2

    return SceneBadge(
      text: badge.text,
      color: badge.color,
      frame: Rect(
        origin: Point(x: left, y: point.y - size.height / 2),
        size: size,
      ),
    )
  }
}
