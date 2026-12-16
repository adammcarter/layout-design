import CoreGeometry
import CoreLayout

/// What one note's card is judged against: the walls, lines, earlier pins and group outlines
/// round it, and its item.
struct NoteSurroundings: Sendable {
  /// How far two things may pass each other before it counts: room for rounding.
  static let give = 0.5

  /// The smallest gap between a card and its item that is beside it.
  static let nearest = 8.0

  /// The largest gap between a card and its item that is beside it.
  static let farthest = 160.0

  /// Every wall but the note's own item and the earlier notes' cards.
  let walls: [Rect]

  /// The earlier notes' cards: walls to a card, but not to a pin, since every pin is drawn
  /// behind every card.
  let cards: [Rect]

  /// Each route's stretches.
  let lines: [[Stretch]]

  /// Earlier notes' pins.
  let pins: [Stretch]

  /// Each group's outline.
  let borders: [[Stretch]]

  /// The note's item.
  let anchor: Rect

  /// The lane of the note's pin.
  let lane: RouteLane

  /// The four sides of a rectangle.
  static func outline(of frame: Rect) -> [Stretch] {
    let corners = [
      Point(x: frame.minX, y: frame.minY),
      Point(x: frame.maxX, y: frame.minY),
      Point(x: frame.maxX, y: frame.maxY),
      Point(x: frame.minX, y: frame.maxY),
      Point(x: frame.minX, y: frame.minY),
    ]
    return Stretch.stretches(of: corners)
  }

  /// The gap between two rectangles, across or down, whichever is the wider; below zero when
  /// they overlap. The same as the layout's own.
  static func gap(
    between first: Rect,
    and second: Rect,
  ) -> Double {
    max(
      max(second.minX - first.maxX, first.minX - second.maxX),
      max(second.minY - first.maxY, first.minY - second.maxY),
    )
  }

  func isBeside(_ card: Rect) -> Bool {
    let gap = Self.gap(between: card, and: anchor)
    return gap >= Self.nearest - Self.give && gap <= Self.farthest + Self.give
  }

  /// Walls under the card, its own item among them.
  func wallsUnder(_ card: Rect) -> Int {
    let inside = card.insetBy(horizontal: Self.give, vertical: Self.give)
    let isOverItem = inside.intersects(anchor) ? 1 : 0
    return (walls + cards).count { wall in
      inside.intersects(wall)
    } + isOverItem
  }

  func linesUnder(_ card: Rect) -> Int {
    lines.count { stretches in
      stretches.contains { stretch in
        stretch.runs(through: card)
      }
    }
  }

  func pinsUnder(_ card: Rect) -> Int {
    pins.count { pin in
      pin.runs(through: card)
    }
  }

  func bordersUnder(_ card: Rect) -> Int {
    borders.count { outline in
      outline.contains { side in
        side.runs(through: card)
      }
    }
  }

  /// The card's pin as the app draws it: one straight stretch from the card's side to its
  /// item's, by the routes' own rule; none when the card lies over its item.
  func pin(of card: Rect) -> Stretch? {
    guard !card.intersects(anchor) else {
      return nil
    }

    let points = Route(from: card, to: anchor, lane: lane).points
    return Stretch(from: points[0], to: points[points.count - 1])
  }

  /// Walls the card's pin passes through, its own item and other notes' cards aside.
  func pinWalls(_ card: Rect) -> Int {
    guard let pin = pin(of: card) else {
      return 0
    }

    return walls.count { wall in
      pin.runs(through: wall)
    }
  }

  /// Whether the card covers nothing at all and its pin is clean.
  func isClear(_ card: Rect) -> Bool {
    wallsUnder(card) == 0 && linesUnder(card) == 0 && pinsUnder(card) == 0
      && bordersUnder(card) == 0 && pinWalls(card) == 0
  }
}
