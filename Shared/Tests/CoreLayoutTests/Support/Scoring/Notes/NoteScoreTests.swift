import CoreGeometry
import Testing

struct NoteScoreTests {
  /// The item every note here is pinned to, unless a test says otherwise.
  private static let item = Rect(x: 0, y: 0, width: 120, height: 44)

  /// A card 220 by 62; the spot it has today on the item is (0, -86).
  private static let card = Size(width: 220, height: 62)

  private static let today = Point(x: 0, y: -86)

  /// A ring of walls round the item from its outline out to 1000.
  private static let ring = [
    Rect(x: -1000, y: -1000, width: 2120, height: 1000),
    Rect(x: -1000, y: 44, width: 2120, height: 1000),
    Rect(x: -1000, y: 0, width: 1000, height: 44),
    Rect(x: 120, y: 0, width: 1000, height: 44),
  ]

  private static func scene(
    walls: [Rect] = [],
    lines: [[Point]] = [],
    borders: [Rect] = [],
  ) -> NoteScene {
    NoteScene(
      walls: [item] + walls,
      lines: lines,
      borders: borders,
      notes: [NoteAnchor(item: .box(0), frame: item, size: card)],
    )
  }

  private static func count(
    _ scene: NoteScene,
    at origin: Point,
  ) throws -> NoteCount {
    try #require(NoteScore(scene: scene, origins: [origin])?.notes.first)
  }

  @Test
  func `a card on the clear spot it has today breaks nothing`() throws {
    let count = try Self.count(Self.scene(), at: Self.today)

    #expect(count.isClear)
    #expect(count.isAtToday)
    #expect(count.isTodayClear)
    #expect(count.brokenRules.isEmpty)
  }

  @Test
  func `a clear card beside its item but off today's clear spot has moved from today`() throws {
    let count = try Self.count(Self.scene(), at: Point(x: 140, y: 0))

    #expect(count.isClear)
    #expect(count.brokenRules == [.movedFromToday])
  }

  @Test(arguments: [
    (Point(x: 128, y: 0), true),
    (Point(x: 280, y: 0), true),
    (Point(x: 127, y: 0), false),
    (Point(x: 281, y: 0), false),
    (Point(x: 0, y: -70), true),
    (Point(x: 0, y: -69), false),
    (Point(x: 0, y: -222), true),
    (Point(x: 0, y: -223), false),
  ])
  func `a card is beside its item from 8 away to 160 away`(
    origin: Point,
    isBeside: Bool,
  ) throws {
    #expect(try Self.count(Self.scene(), at: origin).isBeside == isBeside)
  }

  @Test
  func `a card 200 away is not beside its item`() throws {
    let count = try Self.count(Self.scene(), at: Point(x: 320, y: 0))

    #expect(!count.isBeside)
    #expect(count.brokenRules == [.notBeside, .notClear, .crowded, .movedFromToday])
  }

  @Test
  func `a card on a wall when a wall-free spot exists is over a wall`() throws {
    let wall = Rect(x: 140, y: 0, width: 120, height: 44)
    let count = try Self.count(Self.scene(walls: [wall]), at: Point(x: 140, y: 0))

    #expect(count.wallsUnder == 1)
    #expect(!count.hasNoRoom)
    #expect(count.brokenRules == [.overWall, .notClear, .crowded, .movedFromToday])
  }

  @Test
  func `a card on its own item covers a wall`() throws {
    let count = try Self.count(Self.scene(), at: Point(x: 0, y: -20))

    #expect(count.wallsUnder == 1)
  }

  @Test
  func `a card on a wall when its item is walled in on every side has no room`() throws {
    let score = try #require(NoteScore(scene: Self.scene(walls: Self.ring), origins: [Self.today]))
    let count = try #require(score.notes.first)

    #expect(count.wallsUnder == 1)
    #expect(count.hasNoRoom)
    #expect(score.noRoom == 1)
    #expect(count.brokenRules.isEmpty)
  }

  @Test
  func `a card not beside its item when it has no room still breaks notBeside`() throws {
    let count = try Self.count(Self.scene(walls: Self.ring), at: Point(x: 2000, y: 2000))

    #expect(count.hasNoRoom)
    #expect(!count.isBeside)
    #expect(count.brokenRules == [.notBeside])
  }

  @Test
  func `a pin through a wall counts`() throws {
    let wall = Rect(x: -50, y: 10, width: 20, height: 20)
    let origin = Point(x: -300, y: 0)

    let walled = try Self.count(Self.scene(walls: [wall]), at: origin)
    let open = try Self.count(Self.scene(), at: origin)

    #expect(walled.pinWalls == 1)
    #expect(walled.wallsUnder == 0)
    #expect(!walled.isClear)
    #expect(walled.brokenRules == [.notClear, .crowded, .movedFromToday])
    #expect(open.pinWalls == 0)
  }

  @Test
  func `a line under a card counts and keeps the card off today's spot`() throws {
    let across = [Point(x: -400, y: -50), Point(x: 600, y: -50)]
    let count = try Self.count(Self.scene(lines: [across]), at: Self.today)

    #expect(count.linesUnder == 1)
    #expect(!count.isTodayClear)
    #expect(count.brokenRules == [.notClear, .crowded])
  }

  @Test
  func `a card on a line when a clear spot exists breaks notClear and crowded, no more`() throws {
    let across = [Point(x: -400, y: -50), Point(x: 600, y: -50)]
    let down = [Point(x: 250, y: -20), Point(x: 250, y: 100)]
    let count = try Self.count(Self.scene(lines: [across, down]), at: Point(x: 140, y: 0))

    #expect(count.linesUnder == 1)
    #expect(count.room.hasClearSpot)
    #expect(count.brokenRules == [.notClear, .crowded])
  }

  @Test
  func `a card on a line where every spot has one breaks nothing`() throws {
    let lines = stride(from: -1000.0, through: 1000, by: 100).map { left in
      [Point(x: left, y: -1000), Point(x: left, y: 1000)]
    }
    let count = try Self.count(Self.scene(lines: lines), at: Point(x: 140, y: 0))

    #expect(count.linesUnder > 0)
    #expect(count.room == NoteRoom(
      hasWallFreeSpot: true,
      hasClearSpot: false,
      hasUncrowdedClearSpot: false,
    ))
    #expect(count.brokenRules.isEmpty)
  }

  @Test(arguments: [
    (Rect(x: -50, y: -200, width: 400, height: 150), 1),
    (Rect(x: -100, y: -300, width: 500, height: 290), 0),
    (Rect(x: 500, y: 500, width: 100, height: 100), 0),
    (Rect(x: 20, y: -80, width: 100, height: 40), 1),
  ])
  func `a card across a group's border counts, one wholly inside or outside does not`(
    border: Rect,
    under: Int,
  ) throws {
    let count = try Self.count(Self.scene(borders: [border]), at: Self.today)

    #expect(count.bordersUnder == under)
  }

  @Test
  func `an earlier note's card is a wall for a later one`() throws {
    let other = Rect(x: 400, y: 0, width: 120, height: 44)
    let scene = NoteScene(
      walls: [Self.item, other],
      lines: [],
      borders: [],
      notes: [
        NoteAnchor(item: .box(0), frame: Self.item, size: Self.card),
        NoteAnchor(item: .box(1), frame: other, size: Self.card),
      ],
    )

    let score = try #require(
      NoteScore(scene: scene, origins: [Self.today, Point(x: 100, y: -86)]),
    )

    #expect(score.notes.map(\.wallsUnder) == [0, 1])
  }

  @Test
  func `an earlier note's pin counts under a later card`() throws {
    let other = Rect(x: -240, y: -150, width: 120, height: 44)
    let scene = NoteScene(
      walls: [Self.item, other],
      lines: [],
      borders: [],
      notes: [
        NoteAnchor(item: .box(0), frame: Self.item, size: Self.card),
        NoteAnchor(item: .box(1), frame: other, size: Self.card),
      ],
    )

    let score = try #require(
      NoteScore(scene: scene, origins: [Point(x: 0, y: -300), Point(x: -100, y: -150)]),
    )

    #expect(score.notes.map(\.pinsUnder) == [0, 1])
    #expect(score.notes.map(\.wallsUnder) == [0, 0])
  }

  @Test
  func `notes on one item stack today 8 apart and take a lane each`() {
    let small = Size(width: 220, height: 44)
    let scene = NoteScene(
      walls: [Self.item],
      lines: [],
      borders: [],
      notes: [
        NoteAnchor(item: .box(0), frame: Self.item, size: Self.card),
        NoteAnchor(item: .box(0), frame: Self.item, size: small),
      ],
    )

    #expect(scene.todaySpots == [Self.today, Point(x: 0, y: -138)])
    #expect(scene.lanes.map(\.index) == [0, 1])
    #expect(scene.lanes.map(\.count) == [2, 2])
  }

  /// Two notes on the item, the second 44 high: today the first at (0, -86), the second at
  /// (0, -138).
  private static let stacked = NoteScene(
    walls: [item],
    lines: [],
    borders: [],
    notes: [
      NoteAnchor(item: .box(0), frame: item, size: card),
      NoteAnchor(item: .box(0), frame: item, size: Size(width: 220, height: 44)),
    ],
  )

  @Test
  func `a pin under another note's card is clean, so a stacked note keeps its spot`() throws {
    let score = try #require(NoteScore(scene: Self.stacked, origins: Self.stacked.todaySpots))

    #expect(score.notes.map(\.pinWalls) == [0, 0])
    #expect(score.notes.map(\.isTodayClear) == [true, true])
    #expect(score.brokenRules == [[], []])
  }

  @Test
  func `a pin through a box where the first card would be is not clean`() throws {
    let box = Rect(x: 0, y: -86, width: 220, height: 62)
    let scene = NoteScene(
      walls: [Self.item, box],
      lines: [],
      borders: [],
      notes: [NoteAnchor(item: .box(0), frame: Self.item, size: Size(width: 220, height: 44))],
    )

    let count = try Self.count(scene, at: Point(x: 0, y: -138))

    #expect(count.pinWalls == 1)
  }

  @Test
  func `a stacked note moved off its clear spot has moved from today`() throws {
    let origins = [Self.today, Point(x: 140, y: 0)]
    let score = try #require(NoteScore(scene: Self.stacked, origins: origins))

    #expect(score.brokenRules == [[], [.movedFromToday]])
  }

  @Test
  func `when the first note has gone elsewhere the second takes the first's spot`() throws {
    let moved = Point(x: 140, y: 0)
    let atFirstSpot = try #require(
      NoteScore(scene: Self.stacked, origins: [moved, Point(x: 0, y: -68)]),
    )
    let atOldStack = try #require(
      NoteScore(scene: Self.stacked, origins: [moved, Point(x: 0, y: -138)]),
    )

    #expect(Self.stacked.todaySpots(placedAt: [moved, .zero])[1] == Point(x: 0, y: -68))
    #expect(atFirstSpot.notes.map(\.isAtToday) == [false, true])
    #expect(atFirstSpot.brokenRules == [[.movedFromToday], []])
    #expect(atOldStack.brokenRules == [[.movedFromToday], [.movedFromToday]])
  }

  @Test
  func `a later note stacks 8 above the highest earlier note that sits in the stack`() {
    let small = Size(width: 220, height: 44)
    let scene = NoteScene(
      walls: [Self.item],
      lines: [],
      borders: [],
      notes: [
        NoteAnchor(item: .box(0), frame: Self.item, size: Self.card),
        NoteAnchor(item: .box(0), frame: Self.item, size: small),
        NoteAnchor(item: .box(0), frame: Self.item, size: small),
      ],
    )

    let firstStays = scene.todaySpots(placedAt: [Self.today, Point(x: 140, y: 0), .zero])
    let firstMoves = scene.todaySpots(
      placedAt: [Point(x: 140, y: 0), Point(x: 0, y: -68), .zero],
    )

    #expect(scene.todaySpots == [Self.today, Point(x: 0, y: -138), Point(x: 0, y: -190)])
    #expect(firstStays[2] == Point(x: 0, y: -138))
    #expect(firstMoves[2] == Point(x: 0, y: -120))
  }

  @Test(arguments: [0, 2])
  func `a placement without one origin per note is not scored`(origins: Int) {
    let spots = Array(repeating: Self.today, count: origins)

    #expect(NoteScore(scene: Self.scene(), origins: spots) == nil)
  }
}
