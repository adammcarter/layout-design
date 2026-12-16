import CoreGeometry
import CoreLayout
import Testing

/// A rectangle that says the spot it would like takes it when it is clear and keeps its
/// clearance, else the spot beside its anchor nearest it that does.
struct RoomSearchPreferenceTests {
  /// A box 100 by 40, with room for a rectangle 100 by 40 at 40 on every side.
  private static let anchor = Rect(x: 0, y: 200, width: 100, height: 40)
  private static let size = Size(width: 100, height: 40)

  /// The spot 40 below the anchor, left edges in line.
  private static let below = Point(x: 0, y: 280)

  private static func origin(
    liking spot: Point,
    clearance: Double = 40,
    walls: [Rect] = [],
  ) throws -> Point {
    let request = RoomRequest(
      size: size,
      anchor: anchor,
      stack: 0,
      preference: RoomPreference(origin: spot, clearance: clearance),
    )

    return try #require(RoomSearch(walls: [anchor] + walls).origins(for: [request]).first)
  }

  /// The gap between two rectangles, the wider of across and down; below 0 when they overlap.
  private static func gap(
    _ first: Rect,
    _ second: Rect,
  ) -> Double {
    max(
      max(first.minX - second.maxX, second.minX - first.maxX),
      max(first.minY - second.maxY, second.minY - first.maxY),
    )
  }

  @Test(
    arguments: [
      Point(x: 0, y: 280),
      Point(x: 0, y: 120),
      Point(x: 140, y: 200),
      Point(x: -140, y: 200),
    ],
  )
  func `a liked spot that is clear is taken, not the spot above the anchor`(spot: Point) throws {
    #expect(try Self.origin(liking: spot) == spot)
  }

  /// Over the liked spot, the spot level with it to the left would have its pin pass through
  /// the wall, so the rectangle rises beside the anchor instead.
  @Test(
    arguments: zip(
      [Rect(x: 0, y: 270, width: 100, height: 60), Rect(x: 0, y: 340, width: 100, height: 40)],
      [Point(x: -140, y: 224), Point(x: -140, y: 280)],
    ),
  )
  func `a wall on the liked spot or too near it gives the nearest spot keeping the clearance`(
    wall: Rect,
    expected: Point,
  ) throws {
    let origin = try Self.origin(liking: Self.below, walls: [wall])
    let card = Rect(origin: origin, size: Self.size)

    #expect(origin == expected)
    #expect(Self.gap(card, wall) >= 40)
    #expect(Self.gap(card, Self.anchor) >= 40)
  }

  @Test
  func `a clearance under 8 keeps 8 to the anchor`() throws {
    let origin = try Self.origin(liking: Point(x: 0, y: 244), clearance: 0)

    #expect(Self.gap(Rect(origin: origin, size: Self.size), Self.anchor) >= 8)
  }

  @Test(arguments: [(Double.nan, 40.0), (0, Double.infinity)] as [(Double, Double)])
  func `a liked spot or clearance that is not finite is not searched`(
    left: Double,
    clearance: Double,
  ) throws {
    let origin = try Self.origin(liking: Point(x: left, y: 280), clearance: clearance)

    #expect(origin == Point(x: 0, y: 0))
  }
}
