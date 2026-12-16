import CoreGeometry

/// The straight lines of links, centre to centre.
enum LinkLines {
  /// How many links' lines run through the inside of a box that is not one of their ends.
  static func throughBoxes(
    frames: [Rect],
    links: [SampleLink],
  ) -> Int {
    links.count { link in
      link.from != link.to && frames.indices.contains { box in
        box != link.from && box != link.to && runs(
          from: frames[link.from].center,
          to: frames[link.to].center,
          through: frames[box],
        )
      }
    }
  }

  /// Whether the line runs through the inside of the rectangle; along its border does not count.
  private static func runs(
    from start: Point,
    to end: Point,
    through rect: Rect,
  ) -> Bool {
    let across = end.x - start.x
    let down = end.y - start.y
    let sides = [
      (-across, start.x - rect.minX),
      (across, rect.maxX - start.x),
      (-down, start.y - rect.minY),
      (down, rect.maxY - start.y),
    ]

    var enter = 0.0
    var leave = 1.0
    for (step, room) in sides {
      if step == 0 {
        guard room > 0 else {
          return false
        }
      } else if step < 0 {
        enter = max(enter, room / step)
      } else {
        leave = min(leave, room / step)
      }
    }

    return enter < leave
  }
}
