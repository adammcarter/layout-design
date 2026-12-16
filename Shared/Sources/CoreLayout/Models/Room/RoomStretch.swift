import CoreGeometry

/// One straight stretch of a line, a pin or a border, for telling whether it runs through a
/// rectangle; stretches of the same thing share an owner.
struct RoomStretch: Sendable {
  let from: Point
  let to: Point
  let owner: Int

  /// The box round the stretch, for a quick no.
  let bounds: RoomBox

  init(
    from: Point,
    to: Point,
    owner: Int = 0,
  ) {
    self.from = from
    self.to = to
    self.owner = owner
    bounds = RoomBox(from: from, to: to)
  }

  /// The stretches of a path, corner to corner.
  static func stretches(
    of points: [Point],
    owner: Int = 0,
  ) -> [RoomStretch] {
    zip(points, points.dropFirst()).map { start, end in
      RoomStretch(from: start, to: end, owner: owner)
    }
  }

  /// The four sides of a rectangle.
  static func outline(
    of frame: Rect,
    owner: Int = 0,
  ) -> [RoomStretch] {
    stretches(
      of: [
        Point(x: frame.minX, y: frame.minY),
        Point(x: frame.maxX, y: frame.minY),
        Point(x: frame.maxX, y: frame.maxY),
        Point(x: frame.minX, y: frame.maxY),
        Point(x: frame.minX, y: frame.minY),
      ],
      owner: owner,
    )
  }

  /// Whether the stretch runs through the inside of a rectangle, the rectangle already shrunk
  /// by the give. Along its border, or ending on it, does not count.
  func runs(throughInside inside: RoomBox) -> Bool {
    guard inside.hasArea, bounds.maxX > inside.minX, bounds.minX < inside.maxX,
          bounds.maxY > inside.minY, bounds.minY < inside.maxY
    else {
      return false
    }

    let across = to.x - from.x
    let down = to.y - from.y
    var span = (enter: 0.0, leave: 1.0)
    return Self.clip(&span, step: -across, room: from.x - inside.minX)
      && Self.clip(&span, step: across, room: inside.maxX - from.x)
      && Self.clip(&span, step: -down, room: from.y - inside.minY)
      && Self.clip(&span, step: down, room: inside.maxY - from.y)
      && span.enter < span.leave
  }

  /// Narrows the share of the stretch inside one side's limit; false when a stretch
  /// parallel to the side lies wholly outside it.
  private static func clip(
    _ span: inout (enter: Double, leave: Double),
    step: Double,
    room: Double,
  ) -> Bool {
    if step == 0 {
      return room > 0
    }

    if step < 0 {
      span.enter = max(span.enter, room / step)
    } else {
      span.leave = min(span.leave, room / step)
    }
    return true
  }
}
