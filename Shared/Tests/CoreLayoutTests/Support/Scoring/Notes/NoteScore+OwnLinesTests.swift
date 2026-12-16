import CoreGeometry
import Testing

/// Room to breathe and the note's own item: only the item itself never crowds its card. A
/// route that touches the item (its own arrow; for a note on an arrow, that arrow) and an
/// earlier pin on the same item crowd the card like any other line or pin.
struct NoteScoreOwnLinesTests {
  /// The item every note here is pinned to.
  private static let item = Rect(x: 0, y: 0, width: 120, height: 44)

  /// A card 220 by 62; at the spot it has today, (0, -86), it runs from x 0 to 220 and from
  /// y -86 to -24.
  private static let card = Size(width: 220, height: 62)

  private static let today = Point(x: 0, y: -86)

  private static func scene(lines: [[Point]]) -> NoteScene {
    NoteScene(
      walls: [item],
      lines: lines,
      borders: [],
      notes: [NoteAnchor(item: .box(0), frame: item, size: card)],
    )
  }

  private static func count(
    _ scene: NoteScene,
    at origin: Point,
  ) throws -> NoteCount {
    try #require(NoteScore(scene: scene, origins: [origin])?.notes.first)
  }

  /// The item's own arrow leaves its left side at y 22 and runs straight up past the card:
  /// along the card's left edge, or 7 or 8 to the left of it.
  @Test(arguments: [
    ([Point(x: 0, y: 22), Point(x: 0, y: -300)], 1),
    ([Point(x: 0, y: 22), Point(x: -7, y: 22), Point(x: -7, y: -300)], 1),
    ([Point(x: 0, y: 22), Point(x: -8, y: 22), Point(x: -8, y: -300)], 0),
  ])
  func `the item's own line crowds the card when nearer than 8, edge-on included`(
    line: [Point],
    crowding: Int,
  ) throws {
    let count = try Self.count(Self.scene(lines: [line]), at: Self.today)

    try #require(count.isClear)
    #expect(count.crowding == crowding)
  }

  @Test
  func `an own line along the spot it has today lets the card leave it`() throws {
    let scene = Self.scene(lines: [[Point(x: 0, y: 22), Point(x: 0, y: -300)]])

    let count = try Self.count(scene, at: Point(x: 140, y: 0))

    try #require(count.isTodayClear)
    #expect(count.isTodayCrowded)
    #expect(count.brokenRules.isEmpty)
  }

  /// The first note on the item sits far above it, at (0, -300), and its pin drops at x 52
  /// to the item's top. The second, on the same item, has its right edge 4 or 8 left of it.
  @Test(arguments: [(-172.0, 1), (-176.0, 0)])
  func `an earlier pin on the same item crowds a later card when nearer than 8`(
    left: Double,
    crowding: Int,
  ) throws {
    let scene = NoteScene(
      walls: [Self.item],
      lines: [],
      borders: [],
      notes: [
        NoteAnchor(item: .box(0), frame: Self.item, size: Self.card),
        NoteAnchor(item: .box(0), frame: Self.item, size: Self.card),
      ],
    )

    let score = try #require(
      NoteScore(scene: scene, origins: [Point(x: 0, y: -300), Point(x: left, y: -86)]),
    )
    let later = try #require(score.notes.last)

    try #require(later.isClear)
    #expect(later.crowding == crowding)
  }

  /// The item's own arrow leaves its bottom and runs down, far from the card; the card is 4
  /// from the item above it or beside it.
  @Test(arguments: [Point(x: 0, y: -66), Point(x: 124, y: 0)])
  func `the item itself never crowds the card while its own line keeps away`(
    origin: Point,
  ) throws {
    let scene = Self.scene(lines: [[Point(x: 60, y: 44), Point(x: 60, y: 300)]])

    let count = try Self.count(scene, at: origin)

    try #require(count.linesUnder == 0)
    #expect(count.crowding == 0)
  }
}
