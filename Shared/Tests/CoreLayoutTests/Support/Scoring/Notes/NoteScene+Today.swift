import CoreGeometry
import CoreLayout

extension NoteScene {
  /// How far above its item the first note on it sits today.
  static let rise = 24.0

  /// How far above the highest earlier note in its item's stack a later one sits today.
  static let stackGap = 8.0

  /// The spot each note has today with every note at it: its left edge on its item's, its
  /// bottom 24 above the item's top, or 8 above the note before it on the same item.
  var todaySpots: [Point] {
    todaySpots(placedAt: nil)
  }

  /// The spot each note has today when the notes are placed at the origins given: its left
  /// edge on its item's, its bottom 24 above the item's top, or 8 above the highest earlier
  /// note on the same item that sits in the stack, at its own spot.
  func todaySpots(placedAt origins: [Point]?) -> [Point] {
    var spots: [Point] = []
    for (index, note) in notes.enumerated() {
      let stacked = (0 ..< index).filter { earlier in
        notes[earlier].item == note.item
          && Self.isSame(origin(of: earlier, in: origins, or: spots), spots[earlier])
      }
      let highest = stacked.map { earlier in
        origin(of: earlier, in: origins, or: spots).y
      }.min()
      let bottom = highest.map { top in
        top - Self.stackGap
      } ?? (note.frame.minY - Self.rise)
      spots.append(Point(x: note.frame.minX, y: bottom - note.size.height))
    }

    return spots
  }

  /// Each note's lane for its pin, as the app gives them: its place among the notes on the
  /// same item, of how many there are.
  var lanes: [RouteLane] {
    var counts: [NoteItem: Int] = [:]
    for note in notes {
      counts[note.item, default: 0] += 1
    }

    var seen: [NoteItem: Int] = [:]
    return notes.map { note in
      let index = seen[note.item, default: 0]
      seen[note.item] = index + 1
      return RouteLane(index: index, count: counts[note.item, default: 1])
    }
  }

  /// Whether two origins are the same spot, within the give.
  static func isSame(
    _ first: Point,
    _ second: Point,
  ) -> Bool {
    let give = NoteSurroundings.give
    return abs(first.x - second.x) <= give && abs(first.y - second.y) <= give
  }

  /// Where a note was placed: its origin when there are origins, else its own spot.
  private func origin(
    of index: Int,
    in origins: [Point]?,
    or spots: [Point],
  ) -> Point {
    guard let origins, origins.indices.contains(index) else {
      return spots[index]
    }

    return origins[index]
  }
}
