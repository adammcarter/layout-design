/// A rule a note's placement can break, judged against every spot beside its item.
enum NoteRule: Equatable, Sendable {
  /// The card is closer than 8 to its item, or further than 160.
  case notBeside

  /// Some spot beside the item covers no wall, and the card covers one.
  case overWall

  /// Some spot beside the item covers nothing at all with a clean pin, and the card is not
  /// on such a spot.
  case notClear

  /// Some spot beside the item covers nothing at all with a clean pin and has nothing nearer
  /// than 8 to it, and the card is not on such a spot.
  case crowded

  /// The spot the note has today covers nothing at all with a clean pin and has nothing
  /// nearer than 8 to it, and the card is not there.
  case movedFromToday
}
