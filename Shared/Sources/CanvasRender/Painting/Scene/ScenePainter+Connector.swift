import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CoreGraphics

extension ScenePainter {
  /// The connector's line through its corners, and its heads, all in the line's colour, or
  /// in the app's own when the line saves none; a selected connector's are in the accent
  /// colour, at the same width and with the same dashes. Drawn less than whole, the line is cut
  /// that part of its length from its start, its end head riding the tip of the cut, pointing
  /// along the route there; none of it is drawn at none.
  func paintLine(
    of connector: SceneConnector,
    drawn: Double = 1,
    in context: CGContext,
  ) {
    guard drawn > 0 else {
      return
    }

    let isWhole = drawn >= 1
    let route = isWhole ? connector.points : Self.points(connector.points, cutTo: drawn)
    let endHead = isWhole
      ? connector.endHead
      : connector.endHead.map { head in
        Self.head(head, ridingTipOf: route)
      }
    let line = connector.line
    let color = connector.isSelected
      ? accent ?? palette.selection
      : line.color?.cgColor ?? palette.connectorLine
    context.saveGState()
    defer {
      context.restoreGState()
    }

    context.setStrokeColor(color)
    context.setFillColor(color)

    if line.width > 0 {
      context.saveGState()
      context.addLines(between: Self.linePoints(
        of: route,
        startHead: connector.startHead,
        endHead: endHead,
      ))
      context.setLineWidth(line.width)
      context.setLineJoin(.round)
      Self.apply(line.pattern, to: context)
      context.strokePath()
      context.restoreGState()
    }

    for head in [connector.startHead, endHead].compactMap(\.self) {
      paint(head, lineWidth: line.width, in: context)
    }
  }

  /// The connector's label on a pill of the canvas colour with no outline, and its badge.
  func paintLabel(
    of connector: SceneConnector,
    in context: CGContext,
  ) {
    if let label = connector.label {
      let frame = label.frame.cgRect
      fill(
        Self.path(of: .rectangle, in: frame, cornerRadius: label.cornerRadius),
        with: canvasColor,
        in: context,
      )

      for text in label.texts {
        paintText(text, in: context)
      }
    }

    if let badge = connector.badge {
      paintBadge(badge, in: context)
    }
  }

  /// A filled head is a solid triangle; an open head is its two edges, stroked.
  private func paint(
    _ head: SceneHead,
    lineWidth: Double,
    in context: CGContext,
  ) {
    context.saveGState()
    defer {
      context.restoreGState()
    }

    context.addLines(between: [head.leftCorner.cgPoint, head.tip.cgPoint, head.rightCorner.cgPoint])
    switch head.head {
    case .filled:
      context.closePath()
      context.fillPath()
    case .open:
      context.setLineWidth(max(lineWidth, 1))
      context.setLineJoin(.miter)
      context.setLineCap(.round)
      context.strokePath()
    }
  }

  /// The route's corners cut the part of its length from its start, which is less than 1: the
  /// corners up to the cut, then the point the cut falls at.
  private static func points(
    _ route: [Point],
    cutTo part: Double,
  ) -> [Point] {
    let legs = zip(route, route.dropFirst())
    let length = legs.reduce(0) { total, leg in
      total + hypot(leg.1.x - leg.0.x, leg.1.y - leg.0.y)
    }
    var left = length * part
    var cut = Array(route.prefix(1))
    for (start, end) in legs {
      let leg = hypot(end.x - start.x, end.y - start.y)
      guard leg < left else {
        let share = leg > 0 ? left / leg : 0
        cut.append(Point(
          x: start.x + (end.x - start.x) * share,
          y: start.y + (end.y - start.y) * share,
        ))
        return cut
      }

      left -= leg
      cut.append(end)
    }
    return cut
  }

  /// The head turned about its tip to point along the route's last leg of any length, and moved
  /// so its tip is at the route's end; turned no way when no leg has a length.
  private static func head(
    _ head: SceneHead,
    ridingTipOf route: [Point],
  ) -> SceneHead {
    guard let end = route.last else {
      return head
    }

    let back = Point(
      x: (head.leftCorner.x + head.rightCorner.x) / 2,
      y: (head.leftCorner.y + head.rightCorner.y) / 2,
    )
    let own = atan2(head.tip.y - back.y, head.tip.x - back.x)
    let leg = zip(route, route.dropFirst()).reversed().first { start, end in
      start != end
    }
    let along = leg.map { start, end in
      atan2(end.y - start.y, end.x - start.x)
    } ?? own
    let turn = along - own
    let moved = { (point: Point) -> Point in
      let across = point.x - head.tip.x
      let down = point.y - head.tip.y
      return Point(
        x: end.x + across * cos(turn) - down * sin(turn),
        y: end.y + across * sin(turn) + down * cos(turn),
      )
    }
    return SceneHead(
      head: head.head,
      tip: end,
      leftCorner: moved(head.leftCorner),
      rightCorner: moved(head.rightCorner),
    )
  }

  /// The line's corners, with an end under a filled head pulled back to the back of the
  /// head, so the line's square end does not show beside the head's point.
  private static func linePoints(
    of route: [Point],
    startHead: SceneHead?,
    endHead: SceneHead?,
  ) -> [CGPoint] {
    var points = route.map(\.cgPoint)
    let last = points.count - 1
    guard last > 0 else {
      return points
    }

    if let head = startHead {
      points[0] = lineEnd(at: points[0], comingFrom: points[1], under: head)
    }
    if let head = endHead {
      points[last] = lineEnd(at: points[last], comingFrom: points[last - 1], under: head)
    }
    return points
  }

  private static func lineEnd(
    at end: CGPoint,
    comingFrom previous: CGPoint,
    under head: SceneHead,
  ) -> CGPoint {
    let back = CGPoint(
      x: (head.leftCorner.x + head.rightCorner.x) / 2,
      y: (head.leftCorner.y + head.rightCorner.y) / 2,
    )
    let stretch = hypot(end.x - previous.x, end.y - previous.y)
    let headLength = hypot(end.x - back.x, end.y - back.y)
    guard head.head == .filled, stretch > headLength else {
      return end
    }

    return back
  }
}
