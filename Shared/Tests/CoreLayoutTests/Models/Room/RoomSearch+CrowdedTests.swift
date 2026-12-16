import CoreGeometry
import CoreLayout
import Testing

/// Requests that cannot be given a clear spot, requests walled in to a pocket or two, and input
/// no request should crash on.
struct RoomSearchCrowdedTests {
  private static let anchor = Rect(x: 0, y: 200, width: 100, height: 40)
  private static let size = Size(width: 220, height: 40)

  /// Walls on every side of the anchor, 1 away from it, reaching far past 160.
  private static let below = Rect(x: -700, y: 241, width: 1500, height: 500)
  private static let left = Rect(x: -700, y: 199, width: 699, height: 42)
  private static let right = Rect(x: 101, y: 199, width: 700, height: 42)
  private static let above = Rect(x: -700, y: -500, width: 1500, height: 699)

  /// The wall above split where the stack spot lies across it, so the stack spot covers two
  /// walls and a spot either side of the split covers one.
  private static let aboveLeft = Rect(x: -700, y: -500, width: 750, height: 699)
  private static let aboveRight = Rect(x: 50, y: -500, width: 750, height: 699)

  /// Walls that leave room beside the anchor only in two pockets, each just as wide as a
  /// rectangle: above it, from y 136 down to the anchor, and below it, from the anchor down
  /// to y 288, where the one spot is (0, 248).
  private static let pockets = [
    Rect(x: -700, y: -500, width: 1500, height: 636),
    Rect(x: -700, y: 136, width: 700, height: 900),
    Rect(x: 220, y: 136, width: 580, height: 900),
    Rect(x: 0, y: 288, width: 220, height: 748),
  ]
  private static let pocketBelow = Point(x: 0, y: 248)

  /// Walls that leave room beside the anchor only for one spot, (0, 248), 8 below it.
  private static let slot = [
    Rect(x: -700, y: -500, width: 1500, height: 700),
    Rect(x: -700, y: 200, width: 700, height: 800),
    Rect(x: 100, y: 200, width: 700, height: 40),
    Rect(x: 220, y: 240, width: 580, height: 760),
    Rect(x: 0, y: 290, width: 220, height: 710),
  ]

  private static func request(anchor: Rect = anchor) -> RoomRequest {
    RoomRequest(size: size, anchor: anchor, stack: 0)
  }

  @Test
  func `walled in on every side, the rectangle is still beside its anchor, every time`(
  ) throws {
    let room = RoomCase(
      walls: [Self.anchor, Self.above, Self.below, Self.left, Self.right],
      requests: [Self.request()],
    )

    let origins = room.origins()
    let again = room.origins()
    let count = try #require(room.counts(at: origins)?.first)

    #expect(count.hasNoRoom)
    #expect(count.isBeside)
    #expect(count.brokenRules.isEmpty)
    #expect(origins == again)
  }

  @Test
  func `with no spot free of walls it takes one over the fewest walls`() throws {
    let room = RoomCase(
      walls: [Self.anchor, Self.aboveLeft, Self.aboveRight, Self.below, Self.left, Self.right],
      requests: [Self.request()],
    )

    let count = try #require(room.counts(at: room.origins())?.first)

    #expect(count.hasNoRoom)
    #expect(count.wallsUnder == 1)
    #expect(count.isBeside)
  }

  @Test
  func `with every spot over a line it takes one over the fewest lines`() throws {
    let lines = (-20 ... 20).map { step in
      let height = 20 + 30 * Double(step)
      return [Point(x: -800, y: height), Point(x: 900, y: height)]
    }
    let room = RoomCase(walls: [Self.anchor], lines: lines, requests: [Self.request()])

    let count = try #require(room.counts(at: room.origins())?.first)

    #expect(!count.room.hasClearSpot)
    #expect(count.wallsUnder == 0)
    #expect(count.linesUnder == 1)
    #expect(count.isBeside)
  }

  @Test
  func `an anchor of no size with nothing in the way is given its stack spot`() {
    let point = Rect(x: 300, y: 300, width: 0, height: 0)
    let room = RoomCase(
      lines: [[Point(x: -200, y: 300), Point(x: 800, y: 300)]],
      requests: [Self.request(anchor: point)],
    )

    #expect(room.origins() == [Point(x: 300, y: 236)])
  }

  @Test
  func `an anchor of no size with a wall on its stack spot is placed beside it`() throws {
    let point = Rect(x: 300, y: 300, width: 0, height: 0)
    let room = RoomCase(
      walls: [Rect(x: 320, y: 250, width: 60, height: 20)],
      lines: [[Point(x: -200, y: 300), Point(x: 800, y: 300)]],
      requests: [Self.request(anchor: point)],
    )

    let count = try #require(room.counts(at: room.origins())?.first)

    #expect(count.wallsUnder == 0)
    #expect(count.isBeside)
    #expect(count.brokenRules.isEmpty)
  }

  @Test
  func `no requests give no origins`() {
    let room = RoomCase(walls: [Self.anchor], requests: [])

    #expect(room.origins().isEmpty)
  }

  @Test
  func `an anchor far from every wall is given its stack spot`() {
    let far = Rect(x: 10000, y: 10000, width: 100, height: 40)
    let room = RoomCase(walls: [Self.anchor, far], requests: [Self.request(anchor: far)])

    #expect(room.origins() == [Point(x: 10000, y: 9936)])
  }

  @Test
  func `a pin through a wall costs more than a line under the rectangle`() throws {
    let room = RoomCase(
      walls: [Self.anchor, Rect(x: -700, y: 242, width: 1500, height: 4)] + Self.pockets,
      lines: [[Point(x: -800, y: 156), Point(x: 900, y: 156)]],
      requests: [Self.request()],
    )

    let count = try #require(room.counts(at: room.origins())?.first)
    let below = try #require(room.counts(at: [Self.pocketBelow])?.first)

    try #require(below.wallsUnder == 0 && below.linesUnder == 0 && below.pinWalls == 1)
    #expect(!count.room.hasClearSpot)
    #expect(count.wallsUnder == 0)
    #expect(count.pinWalls == 0)
    #expect(count.linesUnder == 1)
    #expect(count.isBeside)
  }

  @Test
  func `a line is counted once however many of its stretches lie under the rectangle`(
  ) throws {
    let bent = [
      Point(x: -800, y: 158),
      Point(x: 60, y: 158),
      Point(x: 60, y: 170),
      Point(x: 900, y: 170),
    ]
    let straight = [260.0, 275].map { height in
      [Point(x: -800, y: height), Point(x: 900, y: height)]
    }
    let room = RoomCase(
      walls: [Self.anchor] + Self.pockets,
      lines: [bent] + straight,
      requests: [Self.request()],
    )

    let count = try #require(room.counts(at: room.origins())?.first)
    let below = try #require(room.counts(at: [Self.pocketBelow])?.first)

    try #require(below.wallsUnder == 0 && below.linesUnder == 2 && below.pinWalls == 0)
    #expect(!count.room.hasClearSpot)
    #expect(count.wallsUnder == 0)
    #expect(count.linesUnder == 1)
    #expect(count.isBeside)
  }

  @Test
  func `beside starts at a gap of 8, so the one clear spot 8 from the anchor is taken`(
  ) throws {
    let room = RoomCase(walls: [Self.anchor] + Self.slot, requests: [Self.request()])

    let origin = try #require(room.origins().first)
    let count = try #require(room.counts(at: [origin])?.first)
    let gap = NoteSurroundings.gap(between: Rect(origin: origin, size: Self.size), and: Self.anchor)

    #expect(count.isClear)
    #expect(count.isBeside)
    #expect(gap < 12)
  }

  @Test(arguments: RoomOddInput.all)
  func `odd input still gives one finite origin per request`(input: RoomOddInput) {
    let room = RoomCase(walls: input.walls, requests: input.requests)

    let origins = room.origins()

    #expect(origins.count == input.requests.count)
    #expect(origins.allSatisfy { origin in
      origin.x.isFinite && origin.y.isFinite
    })
  }
}

/// Input a search should survive.
struct RoomOddInput: Sendable, CustomTestStringConvertible {
  static let anchor = Rect(x: 0, y: 200, width: 100, height: 40)

  static let all = [
    RoomOddInput(
      testDescription: "a size of zero",
      walls: [anchor],
      requests: [RoomRequest(size: .zero, anchor: anchor, stack: 0)],
    ),
    RoomOddInput(
      testDescription: "a size wider and taller than the reach",
      walls: [anchor, Rect(x: 0, y: 100, width: 60, height: 60)],
      requests: [RoomRequest(size: Size(width: 2000, height: 1000), anchor: anchor, stack: 0)],
    ),
    RoomOddInput(
      testDescription: "walls of negative and of zero size",
      walls: [
        anchor,
        Rect(x: 0, y: 150, width: -50, height: -20),
        Rect(x: 10, y: 140, width: 0, height: 0),
      ],
      requests: [RoomRequest(size: Size(width: 220, height: 40), anchor: anchor, stack: 0)],
    ),
    RoomOddInput(
      testDescription: "an anchor of negative size",
      walls: [],
      requests: [
        RoomRequest(
          size: Size(width: 220, height: 40),
          anchor: Rect(x: 0, y: 200, width: -100, height: -40),
          stack: 0,
        ),
      ],
    ),
    RoomOddInput(
      testDescription: "many requests on one stack, walled in",
      walls: [anchor, Rect(x: -400, y: -400, width: 900, height: 590)],
      requests: (0 ..< 12).map { _ in
        RoomRequest(size: Size(width: 220, height: 40), anchor: anchor, stack: 0)
      },
    ),
  ]

  let testDescription: String
  let walls: [Rect]
  let requests: [RoomRequest]
}
