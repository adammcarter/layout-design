import CoreBehaviour
import CoreGeometry

/// Plain geometry for judging where a scene's notes lie, with half a point of give.
enum NoteRoomCheck {
  static let give = 0.5

  /// Whether the card's inside meets the other rectangle.
  static func covers(
    _ card: Rect,
    _ other: Rect,
  ) -> Bool {
    card.insetBy(horizontal: give, vertical: give).intersects(other)
  }

  /// Whether the gap between the card and the item is at least 8 and at most 160.
  static func isBeside(
    _ card: Rect,
    _ item: Rect,
  ) -> Bool {
    let gap = max(
      max(item.minX - card.maxX, card.minX - item.maxX),
      max(item.minY - card.maxY, card.minY - item.maxY),
    )
    return gap >= 8 - give && gap <= 160 + give
  }

  /// Whether the point lies on the rectangle's outline.
  static func isOnOutline(
    _ point: Point,
    of rect: Rect,
  ) -> Bool {
    let isWithin = point.x >= rect.minX - give && point.x <= rect.maxX + give
      && point.y >= rect.minY - give && point.y <= rect.maxY + give
    let isOnSide = abs(point.x - rect.minX) <= give || abs(point.x - rect.maxX) <= give
      || abs(point.y - rect.minY) <= give || abs(point.y - rect.maxY) <= give
    return isWithin && isOnSide
  }

  /// Every shape's frame but the frames that wrap other shapes: a frame that holds nothing,
  /// with no other shape inside it, is a box like any other.
  static func boxes(in scene: DiagramScene) -> [Rect] {
    let frames = scene.shapes.map(\.frame)
    return scene.shapes.filter { shape in
      shape.form != .frame || !frames.contains { other in
        other != shape.frame && shape.frame.contains(other.center)
      }
    }.map(\.frame)
  }

  /// Every shape's badge and every connector's badge.
  static func badges(in scene: DiagramScene) -> [Rect] {
    scene.shapes.compactMap(\.badge?.frame) + scene.connectors.compactMap(\.badge?.frame)
  }

  /// Whether the pin runs through the rectangle's inside.
  static func runs(
    _ pin: ScenePin,
    through rect: Rect,
  ) -> Bool {
    let inside = rect.insetBy(horizontal: give, vertical: give)
    let across = pin.end.x - pin.start.x
    let down = pin.end.y - pin.start.y
    let limits: [(step: Double, room: Double)] = [
      (-across, pin.start.x - inside.minX),
      (across, inside.maxX - pin.start.x),
      (-down, pin.start.y - inside.minY),
      (down, inside.maxY - pin.start.y),
    ]
    var enter = 0.0
    var leave = 1.0
    for limit in limits {
      if limit.step == 0 {
        if limit.room <= 0 {
          return false
        }
        continue
      }

      let share = limit.room / limit.step
      if limit.step < 0 {
        enter = max(enter, share)
      } else {
        leave = min(leave, share)
      }
    }
    return enter < leave
  }

  /// Every connector's label pill.
  static func labels(in scene: DiagramScene) -> [Rect] {
    scene.connectors.compactMap(\.label?.frame)
  }

  /// Every frame's title label: the title's text with the label's padding, 8 across and 3
  /// down, round it.
  static func titles(in scene: DiagramScene) -> [Rect] {
    let texts = scene.shapes.flatMap(\.texts).filter { text in
      text.role == .frameTitle
    }
    return texts.map { text in
      text.frame.insetBy(horizontal: -8, vertical: -3)
    }
  }

  /// Whether the note's card covers no box, label, badge or title, and none of the other
  /// cards, a parked one included.
  static func coversNothingHard(
    _ note: SceneNote,
    in scene: DiagramScene,
  ) -> Bool {
    let cards = scene.notes.filter { $0.id != note.id }.map(\.frame)
    let walls = boxes(in: scene) + labels(in: scene) + badges(in: scene) + titles(in: scene)
      + cards
    return !walls.contains { wall in
      covers(note.frame, wall)
    }
  }

  /// The card a note has at the spot it has today as the first on its item: left edges in
  /// line, its bottom 24 above the item.
  static func stackSpot(
    of card: Rect,
    on item: Rect,
  ) -> Rect {
    Rect(
      x: item.minX,
      y: item.minY - 24 - card.size.height,
      width: card.size.width,
      height: card.size.height,
    )
  }

  /// Whether the card's inside lies wholly within the frame.
  static func isWhollyInside(
    _ card: Rect,
    _ frame: Rect,
  ) -> Bool {
    let inside = card.insetBy(horizontal: give, vertical: give)
    return inside.minX >= frame.minX && inside.maxX <= frame.maxX
      && inside.minY >= frame.minY && inside.maxY <= frame.maxY
  }

  /// Whether the frame's outline passes through the card's inside: the card meets the frame
  /// but does not lie wholly within it.
  static func straddles(
    _ card: Rect,
    _ frame: Rect,
  ) -> Bool {
    covers(card, frame) && !isWhollyInside(card, frame)
  }

  /// Whether some stretch of the line, corner to corner, runs through the card's inside.
  static func liesOver(
    _ card: Rect,
    line points: [Point],
  ) -> Bool {
    zip(points, points.dropFirst()).contains { start, end in
      runs(ScenePin(start: start, end: end), through: card)
    }
  }
}
