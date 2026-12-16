import CoreGeometry
import CoreLayout
import Testing

/// Room to breathe and the anchor's own lines: only the anchor itself never crowds a
/// rectangle. A line that touches the anchor (its own arrow; for an anchor of no size on an
/// arrow, that arrow) crowds it like any other line, so a rectangle pushed off its spot by
/// its own arrow keeps 8 from that arrow, and one whose spot has its own arrow along an edge
/// moves.
struct RoomSearchOwnLinesTests {
  /// A box 100 by 40; a rectangle 44 high at its stack spot, (0, 32), runs to (220, 76).
  private static let anchor = Rect(x: 0, y: 100, width: 100, height: 40)
  private static let size = Size(width: 220, height: 44)

  private static func request(anchor: Rect = anchor) -> RoomRequest {
    RoomRequest(size: size, anchor: anchor, stack: 0)
  }

  /// Whether no stretch of the line comes nearer than 8 to the rectangle: the gap across or
  /// down, whichever is the wider, is at least 8 less the give, for every stretch.
  private static func keeps8(
    _ line: [Point],
    from rect: Rect,
  ) -> Bool {
    zip(line, line.dropFirst()).allSatisfy { start, end in
      let gap = max(
        max(min(start.x, end.x) - rect.maxX, rect.minX - max(start.x, end.x)),
        max(min(start.y, end.y) - rect.maxY, rect.minY - max(start.y, end.y)),
      )
      return gap >= 8 - 0.5
    }
  }

  @Test
  func `a box's own arrow up through its stack spot leaves the rectangle 8 clear of it`(
  ) throws {
    // The arrow leaves the anchor's top at x 36 and runs straight up through the stack spot.
    // The nearest spot 8 clear of it is 8 to its right, at the stack spot's height.
    let line = [Point(x: 36, y: 100), Point(x: 36, y: -200)]
    let room = RoomCase(walls: [Self.anchor], lines: [line], requests: [Self.request()])

    let origin = try #require(room.origins().first)
    let count = try #require(room.counts(at: [origin])?.first)

    #expect(origin == Point(x: 44, y: 32))
    #expect(count.isClear)
    #expect(count.isBeside)
    #expect(Self.keeps8(line, from: Rect(origin: origin, size: Self.size)))
  }

  @Test
  func `an upright arrow along the stack spot's edge moves a rectangle on a point of it`(
  ) throws {
    // The anchor is a point on an arrow straight down at x 100; at its stack spot, (100,
    // 32), the rectangle's left edge lies on the arrow.
    let point = Rect(x: 100, y: 100, width: 0, height: 0)
    let line = [Point(x: 100, y: -200), Point(x: 100, y: 400)]
    let room = RoomCase(lines: [line], requests: [Self.request(anchor: point)])

    let origin = try #require(room.origins().first)
    let count = try #require(room.counts(at: [origin])?.first)

    #expect(origin == Point(x: 108, y: 32))
    #expect(count.isClear)
    #expect(count.isBeside)
    #expect(Self.keeps8(line, from: Rect(origin: origin, size: Self.size)))
  }

  /// The anchor's own arrow leaves its left side at y 120 and runs straight up 8 or 7 left
  /// of the stack spot; at 7 the nearest spot with room is 4 to the right.
  @Test(arguments: [(8.0, Point(x: 0, y: 32)), (7.0, Point(x: 4, y: 32))])
  func `an own arrow 8 from the stack spot leaves the rectangle there, and 7 moves it`(
    gap: Double,
    expected: Point,
  ) throws {
    let line = [Point(x: 0, y: 120), Point(x: -gap, y: 120), Point(x: -gap, y: -200)]
    let room = RoomCase(walls: [Self.anchor], lines: [line], requests: [Self.request()])

    let origin = try #require(room.origins().first)
    let count = try #require(room.counts(at: [origin])?.first)

    #expect(origin == expected)
    #expect(count.isClear)
    #expect(count.crowding == 0)
  }

  @Test
  func `with every clear spot crowded, its own arrows count toward the fewest it takes`(
  ) throws {
    // Walls leave a band beside the anchor from y 192 to 248, so a rectangle 40 high fits
    // there only from y 192 to 208. On the right two of the anchor's own arrows run at
    // y 196 and 244, so every clear spot has two things nearer than 8, both arrows at
    // (108, 200); on the left one arrow runs at y 196, 4 above (-228, 200), where the walls
    // are 8 away. (108, 192), nearer the stack spot, lies over an arrow with one thing near.
    let anchor = Rect(x: 0, y: 200, width: 100, height: 40)
    let request = RoomRequest(size: Size(width: 220, height: 40), anchor: anchor, stack: 0)
    let room = RoomCase(
      walls: [
        anchor,
        Rect(x: -1000, y: -1000, width: 2500, height: 1192),
        Rect(x: -1000, y: 248, width: 2500, height: 1000),
      ],
      lines: [
        [Point(x: 50, y: 200), Point(x: 50, y: 196), Point(x: 1000, y: 196)],
        [Point(x: 50, y: 240), Point(x: 50, y: 244), Point(x: 1000, y: 244)],
        [Point(x: 50, y: 200), Point(x: 50, y: 196), Point(x: -1000, y: 196)],
      ],
      requests: [request],
    )
    let right = try #require(room.counts(at: [Point(x: 108, y: 200)])?.first)
    let left = try #require(room.counts(at: [Point(x: -228, y: 200)])?.first)
    let overArrow = try #require(room.counts(at: [Point(x: 108, y: 192)])?.first)
    try #require(right.isClear && right.crowding == 2)
    try #require(left.isClear && left.crowding == 1)
    try #require(overArrow.linesUnder == 1 && overArrow.crowding == 1)

    let origin = try #require(room.origins().first)
    let count = try #require(room.counts(at: [origin])?.first)

    try #require(count.room.hasClearSpot && !count.room.hasUncrowdedClearSpot)
    #expect(origin == Point(x: -228, y: 200))
    #expect(count.isClear)
    #expect(count.isBeside)
    #expect(count.crowding == 1)
  }
}
