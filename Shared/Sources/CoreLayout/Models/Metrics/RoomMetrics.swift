/// Every number a rectangle finding room beside its anchor uses: the one rule for where a note
/// with no saved place sits.
public enum RoomMetrics {
  /// How far above its anchor the first rectangle of a stack sits at its stack spot.
  static let rise = 24.0

  /// How far above the highest earlier rectangle of its stack, at its own stack spot, a later
  /// one sits.
  static let stackGap = 8.0

  /// The smallest gap between a rectangle and its anchor that is beside it: the same 8 as the
  /// stack gap, so a stack starts no nearer its anchor than its rectangles sit to each other.
  static let nearest = stackGap

  /// The largest gap between a rectangle and its anchor that is beside it: room for a second
  /// rectangle stacked over a tall first one.
  static let farthest = 160.0

  /// How near a thing may come to a rectangle before it crowds it. The same 8 as the stack
  /// gap and the least gap to the anchor, so stacked rectangles and a lone one above its
  /// anchor are not crowded by the rule itself.
  public static let breathingRoom = stackGap

  /// How far two things may pass each other before it counts: room for rounding.
  static let give = 0.5

  /// How far apart the spots beside an anchor are that a rectangle is tried at.
  static let step = 4.0

  /// How far either side of a straight stretch the strip reaches that is tested to find the
  /// places across it at which the stretch passes through a rectangle. The places along it
  /// are already found, so any amount above nothing gives the same answer.
  static let strip = 1.0

  /// The most spots beside one anchor that are searched. A request with more (an anchor or
  /// rectangle far larger than any diagram draws) is not searched: it takes the spot it has
  /// today. About four times the spots beside a group 5000 by 3000 with a rectangle 220 by 44.
  static let mostSpots = 5_000_000.0
}
