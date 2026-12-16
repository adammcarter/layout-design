import CoreGeometry
import CoreLayout
import Testing

/// Room to breathe: a rectangle keeps 8 or more from every wall, card, line, pin and border
/// when some clear spot beside its anchor lets it, though never at the cost of covering
/// anything; its own anchor never crowds it, though the anchor's own lines and earlier pins
/// on it do.
struct RoomSearchBreathingTests {
  /// A box 100 by 40; a rectangle 40 high at its stack spot runs from (0, 136) to (220, 176).
  private static let anchor = Rect(x: 0, y: 200, width: 100, height: 40)
  private static let stackSpot = Point(x: 0, y: 136)
  private static let size = Size(width: 220, height: 40)

  /// Walls that leave room beside the anchor above it only in a pocket from x -4 to 224 and
  /// from y 132 down, so every rectangle there, the stack spot included, has a wall 4 or
  /// nearer on its left or right; below the anchor, from y 240 down, nothing is walled.
  private static let pocket = [
    Rect(x: -1000, y: -1000, width: 2224, height: 1132),
    Rect(x: -1000, y: 132, width: 996, height: 108),
    Rect(x: 224, y: 132, width: 1000, height: 108),
  ]

  /// Lines 36 apart across everything below the anchor, so every rectangle there lies over
  /// one, and some lie over one with no other nearer than 8.
  private static let rungs = stride(from: 244.0, through: 460, by: 36).map { height in
    [Point(x: -1000, y: height), Point(x: 1300, y: height)]
  }

  private static func request(
    anchor: Rect = anchor,
    stack: Int = 0,
  ) -> RoomRequest {
    RoomRequest(size: size, anchor: anchor, stack: stack)
  }

  @Test(
    arguments: [
      Rect(x: 0, y: 96, width: 220, height: 40),
      Rect(x: 220, y: 136, width: 50, height: 40),
      Rect(x: 0, y: 92, width: 220, height: 40),
      Rect(x: 227, y: 136, width: 50, height: 40),
    ],
  )
  func `a wall nearer than 8 to the stack spot moves the rectangle to a spot with room`(
    wall: Rect,
  ) throws {
    let room = RoomCase(walls: [Self.anchor, wall], requests: [Self.request()])

    let origin = try #require(room.origins().first)
    let count = try #require(room.counts(at: [origin])?.first)

    #expect(origin != Self.stackSpot)
    #expect(count.isClear)
    #expect(count.isBeside)
    #expect(count.crowding == 0)
    #expect(count.brokenRules.isEmpty)
  }

  @Test
  func `walls exactly 8 from the stack spot leave the rectangle there`() {
    let room = RoomCase(
      walls: [
        Self.anchor,
        Rect(x: 0, y: 88, width: 220, height: 40),
        Rect(x: 228, y: 136, width: 50, height: 40),
      ],
      requests: [Self.request()],
    )

    #expect(room.origins() == [Self.stackSpot])
  }

  @Test
  func `a rectangle would rather be crowded than lie over a line`() throws {
    let room = RoomCase(
      walls: [Self.anchor] + Self.pocket,
      lines: Self.rungs,
      requests: [Self.request()],
    )
    let overLine = try #require(room.counts(at: [Point(x: 0, y: 252)])?.first)
    try #require(overLine.linesUnder == 1 && overLine.crowding == 0 && overLine.isBeside)

    let count = try #require(room.counts(at: room.origins())?.first)

    try #require(count.room.hasClearSpot && !count.room.hasUncrowdedClearSpot)
    #expect(count.isClear)
    #expect(count.crowding > 0)
    #expect(count.isBeside)
    #expect(count.brokenRules.isEmpty)
  }

  @Test
  func `a rectangle would rather move further than be crowded`() throws {
    let room = RoomCase(walls: [Self.anchor] + Self.pocket, requests: [Self.request()])
    let atStack = try #require(room.counts(at: [Self.stackSpot])?.first)
    try #require(atStack.isClear && atStack.crowding > 0)

    let origin = try #require(room.origins().first)
    let count = try #require(room.counts(at: [origin])?.first)

    #expect(origin.y >= Self.anchor.maxY)
    #expect(count.isClear)
    #expect(count.crowding == 0)
    #expect(count.brokenRules.isEmpty)
  }

  @Test
  func `with every clear spot crowded, it takes one crowded by the fewest things`() throws {
    let walls = [
      Rect(x: -1000, y: -1000, width: 2300, height: 1100),
      Rect(x: -1000, y: 100, width: 997, height: 140),
      Rect(x: 223, y: 100, width: 1000, height: 140),
      Rect(x: -1000, y: 240, width: 996, height: 1000),
      Rect(x: 230, y: 240, width: 1000, height: 1000),
      Rect(x: -4, y: 300, width: 234, height: 1000),
    ]
    let room = RoomCase(walls: [Self.anchor] + walls, requests: [Self.request()])
    let atStack = try #require(room.counts(at: [Self.stackSpot])?.first)
    let below = try #require(room.counts(at: [Point(x: 0, y: 248)])?.first)
    try #require(atStack.isClear && atStack.crowding == 2)
    try #require(below.isClear && below.crowding == 1)

    let count = try #require(room.counts(at: room.origins())?.first)

    try #require(count.room.hasClearSpot && !count.room.hasUncrowdedClearSpot)
    #expect(count.isClear)
    #expect(count.isBeside)
    #expect(count.crowding == 1)
  }

  @Test(arguments: RoomCrowder.allCases)
  func `a line, a border, an earlier pin or a card nearer than 8 crowds the stack spot too`(
    crowder: RoomCrowder,
  ) throws {
    let room = crowder.room(anchor: Self.anchor, request: Self.request(stack: 1))
    let atStack = try #require(room.counts(at: room.scene.todaySpots)?.last)
    try #require(atStack.isClear && atStack.crowding == 1)

    let origins = room.origins()
    let counts = try #require(room.counts(at: origins))

    #expect(origins.last != Self.stackSpot)
    #expect(counts.last?.isClear == true)
    #expect(counts.last?.crowding == 0)
    #expect(counts.map(\.brokenRules) == counts.map { _ in [] })
  }

  @Test(arguments: [1, 3])
  func `a rectangle's own anchor never crowds it, so a stack sits 24 up and 8 apart`(
    count: Int,
  ) throws {
    let heights = Array([40.0, 62, 33].prefix(count))
    let room = RoomCase(
      walls: [Self.anchor],
      requests: heights.map { height in
        RoomRequest(size: Size(width: 220, height: height), anchor: Self.anchor, stack: 0)
      },
    )

    let origins = room.origins()
    let counts = try #require(room.counts(at: origins))

    #expect(origins == room.stackSpots(placedAt: origins))
    #expect(origins.first == Self.stackSpot)
    #expect(counts.map(\.crowding) == Array(repeating: 0, count: count))
    #expect(counts.map(\.brokenRules) == Array(repeating: [], count: count))
  }
}

/// The rules of room to breathe that turn on what the search sees: the pins that crowd, how
/// far beyond its reach it looks, and what it counts as crowding once it lies under.
extension RoomSearchBreathingTests {
  /// Walls round a band beside the anchor, from y 192 to 248, so a rectangle 40 high is clear
  /// there only from y 192 to 208, and has 8 to the walls above and below only at y 200.
  private static let band = [
    Rect(x: -1000, y: -1000, width: 2500, height: 1192),
    Rect(x: -1000, y: 248, width: 2500, height: 1000),
  ]

  @Test
  func `an earlier pin on the same anchor nearer than 8 moves a later rectangle off its spot`(
  ) throws {
    // The first, 64 by 60, is walled off its stack spot and off every spot within 24 of the
    // anchor: walls 8 from it on its left and right, and one 64 below it, too near for a
    // rectangle 60 high but room for the second. So it goes 48 up, to (0, 68). Its pin drops
    // from x 24 to the anchor's top, 4 to the right of the second's stack spot.
    let room = RoomCase(
      walls: [
        Self.anchor,
        Rect(x: -1000, y: -1000, width: 992, height: 2000),
        Rect(x: 28, y: 136, width: 72, height: 40),
        Rect(x: 108, y: -1000, width: 1000, height: 2000),
        Rect(x: -1000, y: 304, width: 2108, height: 1000),
      ],
      requests: [
        RoomRequest(size: Size(width: 64, height: 60), anchor: Self.anchor, stack: 0),
        RoomRequest(size: Size(width: 20, height: 40), anchor: Self.anchor, stack: 0),
      ],
    )
    let atStack = try #require(room.counts(at: [Point(x: 0, y: 68), Self.stackSpot])?.last)
    try #require(atStack.isClear && atStack.crowding == 1)
    try #require(atStack.room.hasUncrowdedClearSpot)

    let origins = room.origins()
    let counts = try #require(room.counts(at: origins))

    try #require(origins.first == Point(x: 0, y: 68))
    #expect(origins.last != Self.stackSpot)
    #expect(counts.last?.isClear == true)
    #expect(counts.last?.crowding == 0)
    #expect(counts.map(\.brokenRules) == [[], []])
  }

  @Test
  func `a wall just past the farthest spot still crowds the rectangle there`() throws {
    // Lines at x 250 and -150 leave one clear spot with room on each side of the anchor, at
    // the farthest gap: (260, 200) on the right, nearer its stack spot, and (-380, 200) on
    // the left. A wall 6 right of the first lies 2 past where the rectangle could reach.
    let room = RoomCase(
      walls: [Self.anchor, Rect(x: 486, y: 192, width: 1000, height: 56)] + Self.band,
      lines: [
        [Point(x: 250, y: 192), Point(x: 250, y: 248)],
        [Point(x: -150, y: 192), Point(x: -150, y: 248)],
      ],
      requests: [Self.request()],
    )
    let right = try #require(room.counts(at: [Point(x: 260, y: 200)])?.first)
    let left = try #require(room.counts(at: [Point(x: -380, y: 200)])?.first)
    try #require(right.isClear && right.crowding == 1)
    try #require(left.isClear && left.crowding == 0)

    let origin = try #require(room.origins().first)
    let count = try #require(room.counts(at: [origin])?.first)

    #expect(origin == Point(x: -380, y: 200))
    #expect(count.crowding == 0)
    #expect(count.brokenRules.isEmpty)
  }

  @Test
  func `a line under the rectangle is not counted again as crowding it`() throws {
    // Every spot lies over a line. On the right of the anchor, nearer its stack spot, the
    // line is the anchor's own and a wall 4 above or below crowds every spot; on the left the
    // line touches nothing else and nothing comes near (-228, 200).
    let room = RoomCase(
      walls: [Self.anchor, Rect(x: 104, y: 192, width: 1000, height: 4)] + Self.band,
      lines: [
        [Point(x: 100, y: 220), Point(x: 1000, y: 220)],
        [Point(x: -1000, y: 220), Point(x: -20, y: 220)],
      ],
      requests: [Self.request()],
    )
    let right = try #require(room.counts(at: [Point(x: 108, y: 200)])?.first)
    try #require(right.linesUnder == 1 && right.crowding == 1)

    let origin = try #require(room.origins().first)
    let count = try #require(room.counts(at: [origin])?.first)

    try #require(!count.room.hasClearSpot)
    #expect(origin == Point(x: -228, y: 200))
    #expect(count.linesUnder == 1)
    #expect(count.crowding == 0)
    #expect(count.brokenRules.isEmpty)
  }

  @Test
  func `an earlier pin that touches the anchor still counts under a later rectangle`() throws {
    // Cards leave the first, 220 by 100, one clear spot, (-228, -40), up and to the left,
    // whose pin slants down under the cards to the anchor's top, across the second's stack
    // spot; they leave the second room from y 112 down to the anchor, x -8 to 280.
    let room = RoomCase(
      cards: [
        Rect(x: -1000, y: -1000, width: 2000, height: 960),
        Rect(x: -1000, y: -40, width: 772, height: 100),
        Rect(x: -8, y: -40, width: 1008, height: 152),
        Rect(x: -1000, y: 60, width: 992, height: 940),
        Rect(x: 280, y: 112, width: 720, height: 888),
        Rect(x: -8, y: 240, width: 288, height: 760),
      ],
      requests: [
        RoomRequest(size: Size(width: 220, height: 100), anchor: Self.anchor, stack: 0),
        Self.request(),
      ],
    )
    let atStack = try #require(room.counts(at: [Point(x: -228, y: -40), Self.stackSpot])?.last)
    try #require(atStack.pinsUnder == 1 && atStack.wallsUnder == 0 && atStack.crowding == 0)

    let origins = room.origins()
    let counts = try #require(room.counts(at: origins))

    try #require(origins.first == Point(x: -228, y: -40))
    #expect(counts.last?.isClear == true)
    #expect(counts.last?.pinsUnder == 0)
    #expect(counts.map(\.brokenRules) == [[], []])
  }
}

/// A thing other than a wall that comes 4 from the stack spot of a request on the anchor
/// (0, 200, 100, 40), along the top of the rectangle there.
enum RoomCrowder: CaseIterable, Sendable {
  case line
  case border
  case pin
  case card

  /// The case with this crowder and the request, last.
  func room(
    anchor: Rect,
    request: RoomRequest,
  ) -> RoomCase {
    switch self {
    case .line:
      RoomCase(
        walls: [anchor],
        lines: [[Point(x: -1000, y: 132), Point(x: 1300, y: 132)]],
        requests: [request],
      )
    case .border:
      RoomCase(
        walls: [anchor],
        borders: [Rect(x: -300, y: -200, width: 800, height: 332)],
        requests: [request],
      )
    case .pin:
      RoomCase(
        walls: [anchor],
        requests: [
          RoomRequest(
            size: request.size,
            anchor: Rect(x: 110, y: 132, width: 0, height: 0),
            stack: 0,
          ),
          request,
        ],
      )
    case .card:
      RoomCase(
        walls: [anchor],
        cards: [Rect(x: 0, y: 92, width: 220, height: 40)],
        requests: [request],
      )
    }
  }
}
