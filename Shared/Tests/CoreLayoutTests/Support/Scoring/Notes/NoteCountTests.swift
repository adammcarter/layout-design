import Testing

struct NoteCountTests {
  private static let roomy = NoteRoom(
    hasWallFreeSpot: true,
    hasClearSpot: true,
    hasUncrowdedClearSpot: true,
  )

  /// Every clear spot beside the item has something nearer than 8 to it.
  private static let tight = NoteRoom(
    hasWallFreeSpot: true,
    hasClearSpot: true,
    hasUncrowdedClearSpot: false,
  )

  private static let unclear = NoteRoom(
    hasWallFreeSpot: true,
    hasClearSpot: false,
    hasUncrowdedClearSpot: false,
  )

  private static let none = NoteRoom(
    hasWallFreeSpot: false,
    hasClearSpot: false,
    hasUncrowdedClearSpot: false,
  )

  private static func count(
    walls: Int = 0,
    isBeside: Bool = true,
    lines: Int = 0,
    crowding: Int = 0,
    isAtToday: Bool = true,
    isTodayClear: Bool = true,
    isTodayCrowded: Bool = false,
    room: NoteRoom = roomy,
  ) -> NoteCount {
    NoteCount(
      wallsUnder: walls,
      isBeside: isBeside,
      linesUnder: lines,
      pinsUnder: 0,
      bordersUnder: 0,
      pinWalls: 0,
      crowding: crowding,
      isAtToday: isAtToday,
      isTodayClear: isTodayClear,
      isTodayCrowded: isTodayCrowded,
      room: room,
    )
  }

  private static let cases: [(NoteCount, [NoteRule])] = [
    (count(), []),
    (count(isBeside: false), [.notBeside, .notClear, .crowded]),
    (count(walls: 1), [.overWall, .notClear, .crowded]),
    (count(lines: 1), [.notClear, .crowded]),
    (count(lines: 1, room: unclear), []),
    (count(walls: 1, room: none), []),
    (count(isBeside: false, room: none), [.notBeside]),
    (count(isAtToday: false), [.movedFromToday]),
    (count(isAtToday: false, isTodayClear: false), []),
    (count(crowding: 1), [.crowded]),
    (count(crowding: 3), [.crowded]),
    (count(crowding: 1, room: tight), []),
    (count(lines: 1, room: tight), [.notClear]),
    (count(crowding: 1, room: none), []),
    (count(isAtToday: false, isTodayCrowded: true), []),
    (count(crowding: 1, isAtToday: false, isTodayCrowded: true), [.crowded]),
  ]

  @Test(arguments: cases)
  func `a note breaks the rules the room beside its item lets it keep, and no others`(
    count: NoteCount,
    rules: [NoteRule],
  ) {
    #expect(count.brokenRules == rules)
  }
}
