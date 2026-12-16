import CoreGeometry
import CoreLayout
import Testing

/// Near the anchor: a rectangle moved off the spot it has today would rather be close to its
/// anchor than close to that spot. Every spot within 24 of the anchor, the rise it has today,
/// is as near as any other, and among those the distance from today's spot still chooses;
/// beyond 24 the smaller gap wins. Everything it may cover or be crowded by comes first.
struct RoomSearchNearTests {
  /// A box 120 by 44; a rectangle 220 by 44 at its stack spot runs from (0, 132) to (220, 176).
  private static let anchor = Rect(x: 0, y: 200, width: 120, height: 44)
  private static let stackSpot = Point(x: 0, y: 132)
  private static let size = Size(width: 220, height: 44)

  /// Cards that leave room round the anchor only above it from a gap of 100, at (0, 56) and
  /// up, and below it: they lie over the stack spot and along the anchor's sides, 1 from it.
  private static let sides = [
    Rect(x: -1000, y: 108, width: 2000, height: 91),
    Rect(x: -1000, y: 199, width: 999, height: 46),
    Rect(x: 121, y: 199, width: 879, height: 46),
  ]

  private static func gap(at origin: Point) -> Double {
    NoteSurroundings.gap(between: Rect(origin: origin, size: size), and: anchor)
  }

  private static func room(
    walls: [Rect] = [],
    cards: [Rect] = [],
  ) -> RoomCase {
    RoomCase(
      walls: [anchor] + walls,
      cards: cards,
      requests: [RoomRequest(size: size, anchor: anchor, stack: 0)],
    )
  }

  @Test
  func `a rectangle walled off its spot takes one 24 from its anchor over one nearer its spot`(
  ) throws {
    // The wall takes the stack spot and the right side. Up at (0, 44), gap 112, is 88 from the
    // stack spot; left at (-104, 132), gap 24, is 104 from it, and 9 from the wall.
    let room = Self.room(walls: [Rect(x: 125, y: 96, width: 400, height: 96)])
    let far = try #require(room.counts(at: [Point(x: 0, y: 44)])?.first)
    try #require(far.isClear && far.crowding == 0 && Self.gap(at: Point(x: 0, y: 44)) == 112)
    let near = Point(x: -104, y: 132)
    let atNear = try #require(room.counts(at: [near])?.first)
    try #require(atNear.isClear && atNear.crowding == 0 && atNear.isBeside)

    let origin = try #require(room.origins().first)
    let count = try #require(room.counts(at: [origin])?.first)

    #expect(origin == Point(x: -104, y: 132))
    #expect(Self.gap(at: origin) == 24)
    #expect(count.isClear)
    #expect(count.crowding == 0)
    #expect(count.isBeside)
  }

  @Test
  func `within 24 of the anchor the spot nearer today's wins over a smaller gap`() throws {
    // A wall over the right end of the stack spot: (-28, 132), gap 24, is 28 from it, and
    // (-28, 148), gap 8, is about 32 from it; both are clear with room.
    let room = Self.room(walls: [Rect(x: 200, y: 100, width: 100, height: 60)])
    let lower = Point(x: -28, y: 148)
    let atLower = try #require(room.counts(at: [lower])?.first)
    try #require(atLower.isClear && atLower.crowding == 0 && Self.gap(at: lower) == 8)

    let origin = try #require(room.origins().first)
    let count = try #require(room.counts(at: [origin])?.first)

    #expect(origin == Point(x: -28, y: 132))
    #expect(Self.gap(at: origin) == 24)
    #expect(count.isClear)
    #expect(count.crowding == 0)
  }

  @Test
  func `beyond 24 of the anchor the smaller gap wins over the spot nearer today's`() throws {
    // Above, (0, 56), gap 100, is 76 from the stack spot; below, (0, 284), gap 40, is 152.
    let room = Self.room(cards: Self.sides + [Rect(x: -1000, y: 245, width: 2000, height: 31)])
    let above = Point(x: 0, y: 56)
    let atAbove = try #require(room.counts(at: [above])?.first)
    try #require(atAbove.isClear && atAbove.crowding == 0 && Self.gap(at: above) == 100)
    let atBelow = try #require(room.counts(at: [Point(x: 0, y: 284)])?.first)
    try #require(atBelow.isClear && atBelow.crowding == 0 && atBelow.isBeside)

    let origin = try #require(room.origins().first)
    let count = try #require(room.counts(at: [origin])?.first)

    #expect(origin == Point(x: 0, y: 284))
    #expect(Self.gap(at: origin) == 40)
    #expect(count.isClear)
    #expect(count.crowding == 0)
  }

  @Test
  func `a rectangle would rather be far from its anchor than crowded near it`() throws {
    // Below, the rectangle is clear only from y 252 to 256, 8 to 12 from the anchor, and the
    // cards beside the anchor and below it come nearer than 8 there; above, (0, 56), gap 100,
    // has room.
    let room = Self.room(cards: Self.sides + [Rect(x: -1000, y: 300, width: 2000, height: 1000)])
    let below = Point(x: 0, y: 252)
    let atBelow = try #require(room.counts(at: [below])?.first)
    try #require(atBelow.isClear && atBelow.crowding > 0 && Self.gap(at: below) == 8)

    let origin = try #require(room.origins().first)
    let count = try #require(room.counts(at: [origin])?.first)

    #expect(origin == Point(x: 0, y: 56))
    #expect(Self.gap(at: origin) == 100)
    #expect(count.isClear)
    #expect(count.crowding == 0)
  }
}
