import CoreGeometry
import Testing

/// Room to breathe: a card is crowded by each wall, card, line, pin and border nearer than 8
/// to it without lying under it, and its own item never crowds it.
struct NoteScoreCrowdedTests {
  /// The item every note here is pinned to, unless a test says otherwise.
  private static let item = Rect(x: 0, y: 0, width: 120, height: 44)

  /// A card 220 by 62; at the spot it has today, (0, -86), it runs from x 0 to 220 and from
  /// y -86 to -24.
  private static let card = Size(width: 220, height: 62)

  private static let today = Point(x: 0, y: -86)

  /// A wall 4 above the card at the spot it has today.
  private static let above = Rect(x: 0, y: -110, width: 100, height: 20)

  /// Walls that leave room beside the item only in a pocket above it from x -4 to 224 and
  /// from y -90 down: every card there has a wall 4 or nearer on its left or right.
  private static let pocket = [
    Rect(x: -1000, y: -1000, width: 2224, height: 910),
    Rect(x: -1000, y: -90, width: 996, height: 1090),
    Rect(x: 224, y: -90, width: 1000, height: 1090),
    Rect(x: -4, y: 44, width: 228, height: 956),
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
  func `a clear card with a wall 4 away is crowded while a spot with room to breathe exists`(
  ) throws {
    let count = try Self.count(Self.scene(walls: [Self.above]), at: Self.today)

    #expect(count.isClear)
    #expect(count.crowding == 1)
    #expect(count.room.hasUncrowdedClearSpot)
    #expect(count.brokenRules == [.crowded])
  }

  @Test
  func `a crowded card breaks nothing when every clear spot beside its item is crowded`(
  ) throws {
    let count = try Self.count(Self.scene(walls: Self.pocket), at: Self.today)

    try #require(!count.hasNoRoom)
    try #require(count.room.hasClearSpot)
    #expect(!count.room.hasUncrowdedClearSpot)
    #expect(count.isClear)
    #expect(count.crowding == 3)
    #expect(count.brokenRules.isEmpty)
  }

  @Test
  func `a thing under the card is counted under it and not again as crowding`() throws {
    let wall = Rect(x: 10, y: -80, width: 50, height: 20)
    let bent = [
      Point(x: -400, y: -50),
      Point(x: 300, y: -50),
      Point(x: 300, y: -90),
      Point(x: -400, y: -90),
    ]
    let border = Rect(x: -50, y: -200, width: 400, height: 150)
    let scene = Self.scene(walls: [wall], lines: [bent], borders: [border])

    let count = try Self.count(scene, at: Self.today)

    #expect(count.wallsUnder == 1)
    #expect(count.linesUnder == 1)
    #expect(count.bordersUnder == 1)
    #expect(count.crowding == 0)
  }

  @Test(arguments: [
    Point(x: 128, y: 0),
    Point(x: 0, y: -70),
    Point(x: 124, y: 0),
    Point(x: 0, y: -66),
    Point(x: 0, y: -20),
  ])
  func `the item a note is pinned to never crowds its card, a group's own border included`(
    origin: Point,
  ) throws {
    let box = try Self.count(Self.scene(), at: origin)
    let group = try Self.count(Self.scene(borders: [Self.item]), at: origin)

    #expect(box.crowding == 0)
    #expect(group.crowding == 0)
  }

  @Test(arguments: NoteNeighbour.allCases, [(8.0, 0), (7.0, 1), (0.0, 1)])
  func `a thing 8 from the card does not crowd it, and one nearer does`(
    neighbour: NoteNeighbour,
    gap: (Double, Int),
  ) throws {
    let left = 220 + gap.0
    let scene = switch neighbour {
    case .wall:
      Self.scene(walls: [Rect(x: left, y: -80, width: 40, height: 20)])
    case .line:
      Self.scene(lines: [[Point(x: left, y: -300), Point(x: left, y: 300)]])
    case .border:
      Self.scene(borders: [Rect(x: left, y: -300, width: 300, height: 600)])
    }

    let count = try Self.count(scene, at: Self.today)

    #expect(count.isClear)
    #expect(count.crowding == gap.1)
  }

  /// A line straight down at x 0, along the card's left edge at the spot it has today, ending
  /// at y 0 on the item's top or 10 above it; or at x 60, through the card, ending on the
  /// item. Whether it touches the item makes no difference.
  @Test(arguments: [
    (Point(x: 0, y: -300), Point(x: 0, y: 0), 1, 0),
    (Point(x: 0, y: -300), Point(x: 0, y: -10), 1, 0),
    (Point(x: 60, y: -300), Point(x: 60, y: 0), 0, 1),
    (Point(x: 60, y: -300), Point(x: 60, y: -10), 0, 1),
  ])
  func `a line that touches the note's item crowds it like any other, and under it counts once`(
    start: Point,
    end: Point,
    crowding: Int,
    linesUnder: Int,
  ) throws {
    let count = try Self.count(Self.scene(lines: [[start, end]]), at: Self.today)

    #expect(count.crowding == crowding)
    #expect(count.linesUnder == linesUnder)
  }

  @Test
  func `an arrow through an item of no size crowds a note on it as any other arrow would`(
  ) throws {
    let point = Rect(x: 100, y: 100, width: 0, height: 0)
    let scene = NoteScene(
      walls: [],
      lines: [[Point(x: 100, y: -200), Point(x: 100, y: 400)]],
      borders: [],
      notes: [NoteAnchor(item: .link(0), frame: point, size: Self.card)],
    )
    let beside = NoteScene(
      walls: [],
      lines: [[Point(x: 96, y: -200), Point(x: 96, y: 400)]],
      borders: [],
      notes: [NoteAnchor(item: .link(0), frame: point, size: Self.card)],
    )
    let origin = Point(x: 100, y: 14)

    let own = try Self.count(scene, at: origin)
    let other = try Self.count(beside, at: origin)

    #expect(own.crowding == 1)
    #expect(other.crowding == 1)
  }

  @Test
  func `an earlier note's card and its pin crowd a later card`() throws {
    let other = Rect(x: 400, y: 0, width: 120, height: 44)
    let far = Rect(x: -400, y: -150, width: 120, height: 44)
    let scene = NoteScene(
      walls: [Self.item, other, far],
      lines: [],
      borders: [],
      notes: [
        NoteAnchor(item: .box(0), frame: Self.item, size: Self.card),
        NoteAnchor(item: .box(1), frame: other, size: Self.card),
        NoteAnchor(item: .box(2), frame: far, size: Self.card),
      ],
    )

    let byCard = try #require(
      NoteScore(
        scene: scene,
        origins: [Self.today, Point(x: 224, y: -86), Point(x: -400, y: 300)],
      ),
    )
    let byPin = try #require(
      NoteScore(
        scene: scene,
        origins: [Point(x: 0, y: -300), Point(x: 400, y: -86), Point(x: -164, y: -150)],
      ),
    )

    #expect(byCard.notes.map(\.crowding) == [0, 1, 0])
    #expect(byPin.notes.map(\.pinsUnder) == [0, 0, 0])
    #expect(byPin.notes.map(\.crowding) == [0, 0, 1])
  }

  @Test
  func `notes stacked 8 apart above their item are not crowded`() throws {
    let scene = NoteScene(
      walls: [Self.item],
      lines: [],
      borders: [],
      notes: [
        NoteAnchor(item: .box(0), frame: Self.item, size: Self.card),
        NoteAnchor(item: .box(0), frame: Self.item, size: Size(width: 220, height: 44)),
        NoteAnchor(item: .box(0), frame: Self.item, size: Size(width: 220, height: 80)),
      ],
    )

    let score = try #require(NoteScore(scene: scene, origins: scene.todaySpots))

    #expect(score.notes.map(\.crowding) == [0, 0, 0])
    #expect(score.brokenRules == [[], [], []])
  }

  @Test
  func `a clear spot today that is crowded no longer holds the card there`() throws {
    let elsewhere = Point(x: 140, y: 0)

    let crowdedToday = try Self.count(Self.scene(walls: [Self.above]), at: elsewhere)
    let roomyToday = try Self.count(Self.scene(), at: elsewhere)

    #expect(crowdedToday.isTodayClear)
    #expect(crowdedToday.isTodayCrowded)
    #expect(crowdedToday.crowding == 0)
    #expect(crowdedToday.brokenRules.isEmpty)
    #expect(roomyToday.brokenRules == [.movedFromToday])
  }
}

/// A kind of thing that can lie beside a card.
enum NoteNeighbour: CaseIterable, Sendable {
  case wall
  case line
  case border
}
