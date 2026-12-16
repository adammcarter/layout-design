import CoreGeometry

extension NoteSurroundings {
  /// How near a thing may come to a card before it crowds it: the stack gap, and the least
  /// gap between a card and its item.
  static let breathingRoom = 8.0

  /// Things that come nearer than 8 to the card without lying under it: walls, earlier
  /// notes' cards, routes, earlier pins and group outlines, each counted once. A thing under
  /// the card is counted there and not again here. The note's own item never crowds it, a
  /// group's own outline included; a route or pin that touches the item crowds it like any
  /// other.
  func crowding(_ card: Rect) -> Int {
    let inside = card.insetBy(horizontal: Self.give, vertical: Self.give)
    let reach = Self.breathingRoom - Self.give
    let near = card.insetBy(horizontal: -reach, vertical: -reach)
    let blocks = (walls + cards).count { wall in
      near.intersects(wall) && !inside.intersects(wall)
    }

    let grown = card.insetBy(horizontal: -Self.breathingRoom, vertical: -Self.breathingRoom)
    let ownOutline = Self.outline(of: anchor)
    let paths = lines + pins.map { [$0] } + borders.filter { $0 != ownOutline }
    let nearby = paths.count { stretches in
      Self.passes(stretches, near: grown, notThrough: card)
    }

    return blocks + nearby
  }

  /// How the card lies, with its spot today and the room beside its item.
  func count(
    _ card: Rect,
    today: Point,
  ) -> NoteCount {
    let todayCard = Rect(origin: today, size: card.size)

    return NoteCount(
      wallsUnder: wallsUnder(card),
      isBeside: isBeside(card),
      linesUnder: linesUnder(card),
      pinsUnder: pinsUnder(card),
      bordersUnder: bordersUnder(card),
      pinWalls: pinWalls(card),
      crowding: crowding(card),
      isAtToday: NoteScene.isSame(card.origin, today),
      isTodayClear: isBeside(todayCard) && isClear(todayCard),
      isTodayCrowded: crowding(todayCard) > 0,
      room: room(for: card.size, alsoAt: [today, card.origin]),
    )
  }

  /// Whether some stretch runs through the grown card while none runs through the card.
  private static func passes(
    _ stretches: [Stretch],
    near grown: Rect,
    notThrough card: Rect,
  ) -> Bool {
    stretches.contains { stretch in
      stretch.runs(through: grown)
    } && !stretches.contains { stretch in
      stretch.runs(through: card)
    }
  }
}
