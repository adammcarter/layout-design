import CoreGeometry
import CoreLayout
import Testing

/// Requests the search does not search: one with a number that is not finite, and one with
/// more spots beside its anchor than any diagram could need. Without its guard a request of
/// the first kind would never end, so the suite is given a time limit.
@Suite(.timeLimit(.minutes(1)))
struct RoomSearchUnsearchedTests {
  /// A box 100 by 40; a rectangle 220 by 40 at its stack spot has its origin at (0, 136).
  private static let anchor = Rect(x: 0, y: 200, width: 100, height: 40)
  private static let stackSpot = Point(x: 0, y: 136)
  private static let size = Size(width: 220, height: 40)

  /// A wall on the stack spot of a rectangle 220 by 40 on any anchor whose top left corner is
  /// (0, 200), with room beside it on its right.
  private static let wall = Rect(x: 40, y: 140, width: 100, height: 30)

  private static func request(
    anchor: Rect = anchor,
    stack: Int,
  ) -> RoomRequest {
    RoomRequest(size: size, anchor: anchor, stack: stack)
  }

  /// The last request's stack spot is (0, 0), so a card left there by the odd request would
  /// move it.
  @Test(arguments: RoomNumber.allCases, [Double.nan, .infinity, -.infinity])
  func `a request with a number that is not finite gets (0, 0) and moves no other`(
    number: RoomNumber,
    value: Double,
  ) throws {
    let lastAnchor = Rect(x: 0, y: 64, width: 100, height: 40)
    let walls = [Self.anchor, lastAnchor]
    let first = Self.request(stack: 0)
    let odd = number.setting(value, in: Self.request(stack: 1))
    let last = Self.request(anchor: lastAnchor, stack: 2)
    let room = RoomCase(walls: walls, requests: [first, odd, last])
    let without = RoomCase(walls: walls, requests: [first, last]).origins()
    let carded = RoomCase(
      walls: walls,
      cards: [Rect(origin: Point(x: 0, y: 0), size: Self.size)],
      requests: [first, last],
    ).origins()
    try #require(without.last == Point(x: 0, y: 0) && carded.last != without.last)

    let origins = room.origins()

    #expect(origins == [without[0], Point(x: 0, y: 0), without[1]])
  }

  /// Anchors whose spots for a rectangle 220 by 40 are more than the most searched: one
  /// 20000 by 20000 with 5136 by 5091 spots, and one with 5001 by 1000.
  @Test(
    arguments: [
      Size(width: 20000, height: 20000),
      Size(width: 19460, height: 3636),
    ],
  )
  func `a request with too many spots to search takes its stack spot, wall and all`(
    anchor size: Size,
  ) {
    let anchor = Rect(origin: Self.anchor.origin, size: size)
    let room = RoomCase(
      walls: [anchor, Self.wall],
      requests: [Self.request(anchor: anchor, stack: 0)],
    )

    #expect(room.origins() == [Self.stackSpot])
  }

  @Test
  func `a request with too many spots to search is no card for a later one`() {
    let huge = Rect(x: 0, y: 200, width: 20000, height: 20000)
    let room = RoomCase(
      walls: [Self.anchor],
      requests: [Self.request(anchor: huge, stack: 0), Self.request(stack: 1)],
    )

    #expect(room.origins() == [Self.stackSpot, Self.stackSpot])
  }

  @Test
  func `a request with exactly the most spots, 5000 by 1000, is searched`() throws {
    let anchor = Rect(x: 0, y: 200, width: 19456, height: 3636)
    let room = RoomCase(
      walls: [anchor, Self.wall],
      requests: [Self.request(anchor: anchor, stack: 0)],
    )

    let origin = try #require(room.origins().first)
    let count = try #require(room.counts(at: [origin])?.first)

    #expect(origin != Self.stackSpot)
    #expect(count.isClear)
    #expect(count.isBeside)
  }
}

/// One number of a request: its anchor's origin or size, or its own size.
enum RoomNumber: CaseIterable, Sendable {
  case anchorX
  case anchorY
  case anchorWidth
  case anchorHeight
  case width
  case height

  /// The request with this number set to the value.
  func setting(
    _ value: Double,
    in request: RoomRequest,
  ) -> RoomRequest {
    var request = request
    switch self {
    case .anchorX:
      request.anchor.origin.x = value
    case .anchorY:
      request.anchor.origin.y = value
    case .anchorWidth:
      request.anchor.size.width = value
    case .anchorHeight:
      request.anchor.size.height = value
    case .width:
      request.size.width = value
    case .height:
      request.size.height = value
    }
    return request
  }
}
