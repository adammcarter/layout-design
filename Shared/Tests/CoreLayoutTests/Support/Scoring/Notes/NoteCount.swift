/// How one note's card lies, counted from plain geometry, with the room there is beside its
/// item.
struct NoteCount: Equatable, Sendable {
  /// Walls under the card: boxes that hold nothing, labels, group titles, earlier notes'
  /// cards and the note's own item.
  let wallsUnder: Int

  /// Whether the gap between the card and its item is at least 8 and at most 160.
  let isBeside: Bool

  /// Routes with a stretch through the card's inside.
  let linesUnder: Int

  /// Earlier notes' pins through the card's inside.
  let pinsUnder: Int

  /// Groups whose outline passes through the card's inside.
  let bordersUnder: Int

  /// Walls the note's own pin passes through, its own item and other notes' cards aside.
  let pinWalls: Int

  /// Walls, earlier cards, routes, earlier pins and group outlines that come nearer than 8
  /// to the card without lying under it; never the note's own item, though the item's own
  /// routes and the earlier pins on it crowd it like any other.
  let crowding: Int

  /// Whether the card is at the spot the note has today.
  let isAtToday: Bool

  /// Whether the spot the note has today is beside its item, covers nothing at all and has
  /// a clean pin.
  let isTodayClear: Bool

  /// Whether something comes nearer than 8 to the card at the spot the note has today.
  let isTodayCrowded: Bool

  /// The room there is beside the note's item.
  let room: NoteRoom

  /// Whether the card covers nothing at all and its pin is clean.
  var isClear: Bool {
    wallsUnder == 0 && linesUnder == 0 && pinsUnder == 0 && bordersUnder == 0 && pinWalls == 0
  }

  /// Whether something comes nearer than 8 to the card without lying under it.
  var isCrowded: Bool {
    crowding > 0
  }

  /// Whether no spot beside the item covers no wall: the layout's to fix, not the placer's.
  var hasNoRoom: Bool {
    !room.hasWallFreeSpot
  }

  /// The rules the card breaks; when the note has no room, only that it must be beside its
  /// item.
  var brokenRules: [NoteRule] {
    guard room.hasWallFreeSpot else {
      return isBeside ? [] : [.notBeside]
    }

    let rules: [(NoteRule, Bool)] = [
      (.notBeside, !isBeside),
      (.overWall, wallsUnder > 0),
      (.notClear, room.hasClearSpot && !(isBeside && isClear)),
      (.crowded, room.hasUncrowdedClearSpot && !(isBeside && isClear && !isCrowded)),
      (.movedFromToday, isTodayClear && !isTodayCrowded && !isAtToday),
    ]
    return rules.filter(\.1).map(\.0)
  }
}
