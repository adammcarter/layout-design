import CoreGeometry
import CoreLayout
import Testing

struct RoomSearchTests {
  /// A box 100 by 40; a rectangle 40 high at its stack spot has its origin at (0, 136).
  private static let anchor = Rect(x: 0, y: 200, width: 100, height: 40)
  private static let stackSpot = Point(x: 0, y: 136)

  /// Walls that leave room round the anchor only in a shaft from x -8 to 228: above it as far
  /// as y 126, too short for a rectangle 100 high, and below it, where a pin cannot reach the
  /// stack spot.
  private static let shaft = [
    Rect(x: -500, y: -400, width: 492, height: 1000),
    Rect(x: 228, y: -400, width: 500, height: 1000),
    Rect(x: -8, y: -400, width: 236, height: 526),
  ]

  private static func request(
    height: Double = 40,
    anchor: Rect = anchor,
    stack: Int = 0,
  ) -> RoomRequest {
    RoomRequest(size: Size(width: 220, height: height), anchor: anchor, stack: stack)
  }

  /// The origins the search gives and how each rectangle lies there.
  private static func placed(_ room: RoomCase) throws -> (origins: [Point], counts: [NoteCount]) {
    let origins = room.origins()
    let counts = try #require(room.counts(at: origins))
    return (origins, counts)
  }

  @Test(arguments: [1, 2, 3])
  func `with nothing in the way a stack sits above its anchor, 24 up and 8 apart`(count: Int) {
    let heights = Array([40.0, 62, 33].prefix(count))
    let room = RoomCase(
      walls: [Self.anchor],
      requests: heights.map { height in
        Self.request(height: height)
      },
    )

    let origins = room.origins()
    let bottoms = zip(origins, heights).map { origin, height in
      origin.y + height
    }

    #expect(origins.count == count)
    #expect(origins.map(\.x) == Array(repeating: 0, count: count))
    #expect(bottoms.first == 176)
    #expect(zip(bottoms.dropFirst(), origins).map { bottom, earlier in
      earlier.y - bottom
    } == Array(repeating: 8, count: count - 1))
  }

  @Test
  func `a wall that is exactly the anchor is the anchor itself, not a second wall`() {
    let alone = RoomCase(requests: [Self.request()])
    let walled = RoomCase(walls: [Self.anchor], requests: [Self.request()])

    #expect(alone.origins() == [Self.stackSpot])
    #expect(walled.origins() == alone.origins())
  }

  @Test(
    arguments: [
      Rect(x: 40, y: 140, width: 100, height: 30),
      Rect(x: 0, y: 136, width: 220, height: 40),
      Rect(x: 200, y: 170, width: 60, height: 20),
    ],
  )
  func `a wall on the stack spot sends the rectangle beside its anchor, over no wall`(
    wall: Rect,
  ) throws {
    let room = RoomCase(walls: [Self.anchor, wall], requests: [Self.request()])

    let (origins, counts) = try Self.placed(room)
    let origin = try #require(origins.first)
    let rect = Rect(origin: origin, size: Size(width: 220, height: 40))
    let count = try #require(counts.first)

    #expect(count.wallsUnder == 0)
    #expect(count.isBeside)
    #expect(!rect.intersects(Self.anchor))
    #expect(count.brokenRules.isEmpty)
  }

  @Test
  func `a line under the stack spot sends the rectangle to a spot over no line`() throws {
    let room = RoomCase(
      walls: [Self.anchor],
      lines: [[Point(x: -400, y: 150), Point(x: 700, y: 150)]],
      requests: [Self.request()],
    )

    let count = try #require(Self.placed(room).counts.first)

    #expect(count.linesUnder == 0)
    #expect(count.isBeside)
    #expect(count.brokenRules.isEmpty)
  }

  @Test(
    arguments: [
      Rect(x: -20, y: 160, width: 400, height: 200),
      Rect(x: -10, y: 150, width: 120, height: 100),
    ],
  )
  func `a group's border through the stack spot leaves the rectangle wholly in or out`(
    border: Rect,
  ) throws {
    let room = RoomCase(walls: [Self.anchor], borders: [border], requests: [Self.request()])

    let count = try #require(Self.placed(room).counts.first)

    #expect(count.bordersUnder == 0)
    #expect(count.isBeside)
    #expect(count.brokenRules.isEmpty)
  }

  @Test
  func `a spot whose pin passes through a wall is not taken while a clean one is free`(
  ) throws {
    let room = RoomCase(
      walls: [Self.anchor, Rect(x: -50, y: 180, width: 300, height: 10)],
      requests: [Self.request()],
    )

    let count = try #require(Self.placed(room).counts.first)

    #expect(count.pinWalls == 0)
    #expect(count.isClear)
    #expect(count.isBeside)
  }

  @Test
  func `a pin may pass under a card, so the stack spot is kept`() {
    let room = RoomCase(
      walls: [Self.anchor],
      cards: [Rect(x: -50, y: 184, width: 300, height: 8)],
      requests: [Self.request()],
    )

    #expect(room.origins() == [Self.stackSpot])
  }

  @Test(
    arguments: [
      Rect(x: 0, y: 136, width: 220, height: 40),
      Rect(x: 150, y: 100, width: 220, height: 60),
    ],
  )
  func `a rectangle never lands on a card given at the start`(card: Rect) throws {
    let room = RoomCase(walls: [Self.anchor], cards: [card], requests: [Self.request()])

    let (origins, counts) = try Self.placed(room)
    let origin = try #require(origins.first)
    let rect = Rect(origin: origin, size: Size(width: 220, height: 40))
    let count = try #require(counts.first)

    #expect(!rect.insetBy(horizontal: 0.5, vertical: 0.5).intersects(card))
    #expect(count.wallsUnder == 0)
    #expect(count.isBeside)
    #expect(count.brokenRules.isEmpty)
  }

  @Test
  func `a later rectangle never lands on an earlier one`() throws {
    let other = Rect(x: 150, y: 200, width: 100, height: 40)
    let room = RoomCase(
      walls: [Self.anchor, other],
      requests: [Self.request(), Self.request(anchor: other, stack: 1)],
    )

    let (origins, counts) = try Self.placed(room)

    #expect(origins.first == Self.stackSpot)
    #expect(counts.map(\.wallsUnder) == [0, 0])
    #expect(counts.map(\.brokenRules) == [[], []])
  }

  @Test
  func `when the first of a stack is pushed away the second takes 24 above the anchor`(
  ) throws {
    let room = RoomCase(
      walls: [Self.anchor] + Self.shaft,
      requests: [Self.request(height: 100), Self.request()],
    )

    let (origins, counts) = try Self.placed(room)

    #expect(origins.first != Point(x: 0, y: 76))
    #expect(origins.last == Self.stackSpot)
    #expect(counts.map(\.brokenRules) == [[], []])
  }

  @Test
  func `an earlier rectangle's pin is a line the later ones keep off`() throws {
    let point = Rect(x: 50, y: 300, width: 0, height: 0)
    let other = Rect(x: -150, y: 340, width: 100, height: 40)
    let room = RoomCase(
      walls: [other],
      requests: [Self.request(anchor: point), Self.request(anchor: other, stack: 1)],
    )

    let (origins, counts) = try Self.placed(room)

    #expect(origins.first == Point(x: 50, y: 236))
    #expect(counts.last?.pinsUnder == 0)
    #expect(counts.map(\.brokenRules) == [[], []])
  }

  @Test
  func `a later rectangle whose stack spot is past 160 from the anchor is placed beside it`(
  ) throws {
    // The first, 200 high, sits at its stack spot, (0, -24); the second's, 8 above it at
    // (0, -72), ends 232 above the anchor.
    let room = RoomCase(
      walls: [Self.anchor],
      requests: [Self.request(height: 200), Self.request()],
    )

    let (origins, counts) = try Self.placed(room)
    let stackSpots = room.stackSpots(placedAt: origins)

    try #require(origins.first == Point(x: 0, y: -24))
    try #require(stackSpots.last == Point(x: 0, y: -72))
    #expect(counts.last?.isBeside == true)
    #expect(counts.map(\.brokenRules) == [[], []])
  }
}
