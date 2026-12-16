import CoreGeometry

/// The links between two different boxes of a list, each taken as the straight line between
/// the middles of the two frames it joins.
struct StraightLinks {
  /// The two ends of each link, places in the list.
  let ends: [LinkEnds]

  /// The links of the list that join two different boxes in it; any other is left out.
  init(
    links: [ArrangementLink],
    boxCount: Int,
  ) {
    ends = links.compactMap { link in
      LinkEnds(
        link,
        boxCount: boxCount,
      )
    }
  }

  private init(ends: [LinkEnds]) {
    self.ends = ends
  }

  /// The same links less every one with an end on a box that holds others.
  func betweenLeaves(members: [[Int]]) -> StraightLinks {
    StraightLinks(
      ends: ends.filter { ends in
        members[ends.from].isEmpty && members[ends.to].isEmpty
      },
    )
  }

  /// How the lines lie on the frames: how many pairs of them that share no end cross, and
  /// how long they are in all.
  func measured(on frames: [Rect]) -> StraightLinesMeasure {
    let lines = ends.map { ends in
      StraightLine(
        ends: ends,
        start: frames[ends.from].center,
        end: frames[ends.to].center,
      )
    }

    var measure = StraightLinesMeasure()
    for (place, line) in lines.enumerated() {
      measure.length += line.length
      measure.travel += line.travel
      for other in lines[(place + 1)...] where line.crosses(other) {
        measure.crossings += 1
      }
    }

    return measure
  }
}

/// Links measured over and over on frames where only some boxes move: only the lines a
/// moving box ends are measured, each against the others and against every line that stays.
/// How many lines that stay a moving line crosses is kept for each place it is found at.
struct MovingLinks {
  private let fixed: [StraightLine]
  private let moving: [LinkEnds]
  private var known: [PlacedLine: Int] = [:]

  /// The links split on the frames into those with an end on a moving box and the rest.
  init(
    _ links: StraightLinks,
    moving boxes: Set<Int>,
    on frames: [Rect],
  ) {
    var fixed: [StraightLine] = []
    var moving: [LinkEnds] = []
    for ends in links.ends {
      if boxes.contains(ends.from) || boxes.contains(ends.to) {
        moving.append(ends)
      } else {
        fixed.append(
          StraightLine(
            ends: ends,
            start: frames[ends.from].center,
            end: frames[ends.to].center,
          ),
        )
      }
    }

    self.fixed = fixed
    self.moving = moving
  }

  /// How the moving lines lie once their boxes have moved: how many pairs cross that hold a
  /// moving line, and how long and how far across and along the moving lines run; none as
  /// soon as more pairs than the limit cross.
  mutating func measured(
    on frames: [Rect],
    upTo limit: Int,
  ) -> StraightLinesMeasure? {
    let lines = moving.map { ends in
      StraightLine(
        ends: ends,
        start: frames[ends.from].center,
        end: frames[ends.to].center,
      )
    }

    var measure = StraightLinesMeasure()
    for place in lines.indices {
      let line = lines[place]
      measure.length += line.length
      measure.travel += line.travel
      measure.crossings += fixedCrossings(of: line, at: place)
      guard measure.crossings <= limit else {
        return nil
      }
    }
    for place in lines.indices {
      measure.crossings += lines[place].crossings(with: lines, from: place + 1)
      guard measure.crossings <= limit else {
        return nil
      }
    }

    return measure.crossings <= limit ? measure : nil
  }

  /// How many lines that stay the moving line at a place crosses, where it lies now.
  private mutating func fixedCrossings(
    of line: StraightLine,
    at place: Int,
  ) -> Int {
    let placed = PlacedLine(place: place, start: line.start, end: line.end)
    if let count = known[placed] {
      return count
    }

    let count = line.crossings(with: fixed, from: 0)
    known[placed] = count
    return count
  }
}

/// A moving line, by its place among the moving lines, and where its ends lie.
private struct PlacedLine: Hashable {
  let place: Int
  let start: Point
  let end: Point
}

/// The two ends of a link, places in a list of boxes.
struct LinkEnds {
  let from: Int
  let to: Int

  /// The ends of a link between two different boxes of a list; none for any other link.
  init?(
    _ link: ArrangementLink,
    boxCount: Int,
  ) {
    guard
      (0 ..< boxCount).contains(link.from),
      (0 ..< boxCount).contains(link.to),
      link.from != link.to
    else {
      return nil
    }

    from = link.from
    to = link.to
  }

  /// Whether the two links have an end in common.
  func shares(_ other: LinkEnds) -> Bool {
    from == other.from || from == other.to || to == other.from || to == other.to
  }
}

/// How straight lines lie: how many pairs of them that share no end cross, how long they are
/// in all, and how far they run in all across and along added together.
struct StraightLinesMeasure {
  var crossings = 0
  var length = 0.0
  var travel = 0.0
}

/// The straight line between the middles of the two frames a link joins.
private struct StraightLine {
  let ends: LinkEnds
  let start: Point
  let end: Point

  /// The length of the line.
  var length: Double {
    let across = end.x - start.x
    let down = end.y - start.y
    return (across * across + down * down).squareRoot()
  }

  /// How far the line runs across and down, added together.
  var travel: Double {
    abs(end.x - start.x) + abs(end.y - start.y)
  }

  /// How many of the lines from a place on in a list this one crosses.
  func crossings(
    with lines: [StraightLine],
    from first: Int,
  ) -> Int {
    var count = 0
    var place = first
    while place < lines.count {
      if crosses(lines[place]) {
        count += 1
      }
      place += 1
    }

    return count
  }

  /// Whether the two lines share no end and cross at a point inside both, not where one
  /// only touches the other.
  func crosses(_ other: StraightLine) -> Bool {
    guard !ends.shares(other.ends) else {
      return false
    }

    return Self.side(of: other.start, from: start, to: end)
      * Self.side(of: other.end, from: start, to: end) < 0
      && Self.side(of: start, from: other.start, to: other.end)
      * Self.side(of: end, from: other.start, to: other.end) < 0
  }

  /// Which side of the line from one point to another a point lies: positive on one side,
  /// negative on the other, zero on the line.
  private static func side(
    of point: Point,
    from start: Point,
    to end: Point,
  ) -> Double {
    (end.x - start.x) * (point.y - start.y) - (end.y - start.y) * (point.x - start.x)
  }
}
