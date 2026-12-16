import CoreGeometry
import CoreLayout

/// A hand-made case for `RoomSearch`, judged by the notes' own judge: each request is a
/// note pinned to its stack, the cards given at the start are walls to every rectangle and
/// not to a pin, and each rectangle placed is a card for the later ones and its pin a line.
struct RoomCase {
  var walls: [Rect] = []
  var cards: [Rect] = []
  var lines: [[Point]] = []
  var borders: [Rect] = []
  var requests: [RoomRequest]

  /// The scene the judge sees, with the requests as notes pinned to their stacks.
  var scene: NoteScene {
    NoteScene(
      walls: walls,
      lines: lines,
      borders: borders,
      notes: requests.map { request in
        NoteAnchor(item: .box(request.stack), frame: request.anchor, size: request.size)
      },
    )
  }

  /// The origins the search under test gives.
  func origins() -> [Point] {
    RoomSearch(
      walls: walls,
      cards: cards,
      lines: lines,
      borders: borders,
    ).origins(for: requests)
  }

  /// The spot each request has today when the requests are placed at the origins given:
  /// left edges in line, 24 above its anchor or 8 above the highest earlier one of its stack
  /// that sits at its own spot.
  func stackSpots(placedAt origins: [Point]) -> [Point] {
    scene.todaySpots(placedAt: origins)
  }

  /// How each rectangle lies when the requests are placed at the origins given, counted as
  /// the notes' judge counts a note, crowding included; none when the origins are not one per
  /// request.
  func counts(at origins: [Point]) -> [NoteCount]? {
    guard origins.count == requests.count else {
      return nil
    }

    let scene = scene
    let lanes = scene.lanes
    let spots = scene.todaySpots(placedAt: origins)
    var placed: [Rect] = []
    var pins: [Stretch] = []
    var counts: [NoteCount] = []
    for (index, origin) in origins.enumerated() {
      let request = requests[index]
      let rect = Rect(origin: origin, size: request.size)
      let around = NoteSurroundings(
        walls: walls.filter { $0 != request.anchor },
        cards: cards + placed,
        lines: lines.map(Stretch.stretches(of:)),
        pins: pins,
        borders: borders.map(NoteSurroundings.outline(of:)),
        anchor: request.anchor,
        lane: lanes[index],
      )
      counts.append(around.count(rect, today: spots[index]))
      placed.append(rect)
      if let pin = around.pin(of: rect) {
        pins.append(pin)
      }
    }

    return counts
  }
}
