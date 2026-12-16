import CoreGeometry

/// Finds room for rectangles beside their anchors: each sits beside its anchor, at a gap of 8
/// to 160, at the spot it has today (above the anchor, left edges in line, 24 up, stacked 8
/// apart) when that covers nothing, its pin is clean and nothing comes nearer than 8, else at
/// the spot beside the anchor that covers least and has most room.
///
/// A spot costs most for each wall under the rectangle, then for each wall its pin passes
/// through, then for each line, earlier pin or border under it, then for each thing that
/// crowds it (a wall, card, line, earlier pin or border nearer than 8 and not under it, the
/// anchor's own lines and earlier pins on it included; never the anchor itself), then for
/// each point its gap to the anchor goes past 24 (so a spot within 24 of the anchor is as
/// good as any nearer one), then for each point from the spot it has today. The spot it has
/// today is kept only when it is clear and nothing crowds it; of spots that cost the same, the
/// first in one fixed order wins, so the search gives the same origins every time. The
/// requests are placed in order: each one placed is a card for the later ones, and its pin a
/// line.
///
/// A request may say the spot it would like instead of the spot it has today, and the room it
/// keeps: that spot is tried first and the distance is measured from it, and the rectangle keeps
/// the clearance to its anchor and, where it can, to every wall.
///
/// A request with a size, anchor or preference that is not finite is not searched: it is given the
/// origin (0, 0), is no card for the later ones and has no pin. One with more spots beside
/// its anchor than any diagram could need is not searched either: it takes the spot it has
/// today, likewise no card and no pin.
public struct RoomSearch: Sendable {
  private let walls: [Rect]
  private let cards: [Rect]
  private let lines: [[RoomStretch]]
  private let borders: [Rect]

  /// Creates a search among what is already drawn.
  ///
  /// - Parameters:
  ///   - walls: Rectangles nothing may lie over, which a rectangle's pin may not pass
  ///     through either; a wall exactly equal to a request's anchor is that anchor.
  ///   - cards: Rectangles drawn above every line: nothing may lie over them, but a pin may
  ///     pass under them.
  ///   - lines: Paths, corner to corner, that should not lie under a rectangle.
  ///   - borders: Rectangles whose outline should not pass through a rectangle's inside.
  public init(
    walls: [Rect],
    cards: [Rect] = [],
    lines: [[Point]] = [],
    borders: [Rect] = [],
  ) {
    self.walls = walls
    self.cards = cards
    self.lines = lines.map { points in
      RoomStretch.stretches(of: points)
    }
    self.borders = borders
  }

  /// One origin for each request, in order. A request's pin takes the lane of its place among
  /// the requests with the same stack.
  public func origins(for requests: [RoomRequest]) -> [Point] {
    var placement = RoomPlacement()
    var origins: [Point] = []
    for (request, lane) in zip(requests, Self.lanes(of: requests)) {
      guard Self.isFinite(request) else {
        origins.append(Point(x: 0, y: 0))
        continue
      }

      let stackSpot = placement.stackSpot(for: request)
      let spots = RoomGrid.spotCount(anchor: request.anchor, size: request.size)
      guard spots <= RoomMetrics.mostSpots else {
        origins.append(stackSpot)
        continue
      }

      let around = surroundings(
        of: request,
        lane: lane,
        stackSpot: stackSpot,
        placement: placement,
      )
      let origin = around.bestOrigin(for: request.size, today: stackSpot)
      let card = Rect(origin: origin, size: request.size)

      placement.add(card, stack: request.stack, stackSpot: stackSpot, pin: around.pin(of: card))
      origins.append(origin)
    }

    return origins
  }

  /// What lies within the request's reach: every spot beside its anchor and the spot it has
  /// today, with their pins, and what comes near enough there to crowd them.
  private func surroundings(
    of request: RoomRequest,
    lane: RouteLane,
    stackSpot: Point,
    placement: RoomPlacement,
  ) -> RoomSurroundings {
    let anchor = request.anchor
    let room = RoomMetrics.breathingRoom
    let margin = RoomMetrics.farthest + RoomMetrics.step + room
    let reach = anchor.insetBy(
      horizontal: -(request.size.width + margin),
      vertical: -(request.size.height + margin),
    ).union(Rect(origin: stackSpot, size: request.size).insetBy(horizontal: -room, vertical: -room))

    let inside = RoomBox.inside(of: reach)
    let isNear = { (stretches: [RoomStretch]) in
      stretches.contains { stretch in
        stretch.runs(throughInside: inside)
      }
    }
    let soft = lines + placement.pins.map { [$0] } + borders.map { frame in
      RoomStretch.outline(of: frame)
    }

    // A wall grows by what the request's clearance asks past the room every rectangle keeps,
    // so a rectangle clear of it and not crowded keeps the clearance.
    let clearance = max(request.preference?.clearance ?? 0, RoomMetrics.nearest)
    let growth = clearance - room
    return RoomSurroundings(
      // A wall equal to the anchor is the anchor: the pin ends on it, so it is no wall the
      // pin could pass through.
      walls: walls.filter { wall in
        wall != anchor
      }.map { wall in
        wall.insetBy(horizontal: -growth, vertical: -growth)
      }.filter { wall in
        Self.reaches(wall, into: reach)
      },
      cards: (cards + placement.cards).filter { card in
        Self.reaches(card, into: reach)
      },
      soft: soft.filter(isNear),
      anchor: anchor,
      nearest: clearance,
      lane: lane,
    )
  }

  /// Each request's lane, the one its pin takes: its place among the requests with the same
  /// stack, of how many.
  public static func lanes(of requests: [RoomRequest]) -> [RouteLane] {
    var counts: [Int: Int] = [:]
    for request in requests {
      counts[request.stack, default: 0] += 1
    }

    var seen: [Int: Int] = [:]
    return requests.map { request in
      let index = seen[request.stack, default: 0]
      seen[request.stack] = index + 1
      return RouteLane(index: index, count: counts[request.stack, default: 1])
    }
  }

  /// Whether every number of the request's size, anchor and preference is finite.
  private static func isFinite(_ request: RoomRequest) -> Bool {
    let anchor = request.anchor
    let preference = request.preference.map { preference in
      [preference.origin.x, preference.origin.y, preference.clearance]
    } ?? []
    let numbers = preference + [
      anchor.origin.x,
      anchor.origin.y,
      anchor.size.width,
      anchor.size.height,
      request.size.width,
      request.size.height,
    ]
    return numbers.allSatisfy(\.isFinite)
  }

  /// Whether the rectangle meets the area, touching included.
  private static func reaches(
    _ rect: Rect,
    into area: Rect,
  ) -> Bool {
    rect.minX <= area.maxX && area.minX <= rect.maxX
      && rect.minY <= area.maxY && area.minY <= rect.maxY
  }
}
