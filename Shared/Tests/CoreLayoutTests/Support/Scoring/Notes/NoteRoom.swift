/// What room there is beside a note's item, searched on a grid of 4.
struct NoteRoom: Equatable, Sendable {
  /// Some spot beside the item covers no wall. Without one the note has no room.
  let hasWallFreeSpot: Bool

  /// Some spot beside the item covers nothing at all and has a clean pin.
  let hasClearSpot: Bool

  /// Some spot beside the item covers nothing at all, has a clean pin and has nothing nearer
  /// than 8 to it.
  let hasUncrowdedClearSpot: Bool
}
