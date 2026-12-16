import CoreGeometry

extension LayoutScore {
  /// The room a label needs clear at each of its ends, so its link shows on both sides of it.
  static let labelClearance = 8.0

  /// Counts a placement: each box's frame, the links between them, and the way they flow.
  init(
    frames: [Rect],
    links: [SampleLink],
    flowsDown: Bool,
  ) {
    let gaps = Self.gaps(between: frames)
    let lines = links
      .filter { $0.from != $0.to }
      .map { link in
        (from: frames[link.from].center, to: frames[link.to].center)
      }

    self.init(
      overlaps: gaps.count { $0 < 0 },
      crampedLabels: links.count { link in
        Self.isCramped(link, between: frames, flowsDown: flowsDown)
      },
      crossings: Self.crossings(of: lines),
      againstFlow: lines.count { line in
        flowsDown ? line.to.y <= line.from.y : line.to.x <= line.from.x
      },
      smallestGap: gaps.min() ?? .infinity,
      area: Self.area(holding: frames),
      length: lines.reduce(0) { sum, line in
        sum + abs(line.to.x - line.from.x) + abs(line.to.y - line.from.y)
      },
    )
  }

  /// The gap between two boxes across and down; below zero where their sides pass each other.
  private static func gap(
    _ one: Rect,
    _ other: Rect,
  ) -> (across: Double, down: Double) {
    (
      across: max(other.minX - one.maxX, one.minX - other.maxX),
      down: max(other.minY - one.maxY, one.minY - other.maxY),
    )
  }

  /// The gap between every two boxes: across or down, whichever is the wider.
  private static func gaps(between frames: [Rect]) -> [Double] {
    frames.indices.flatMap { first in
      frames.indices.dropFirst(first + 1).map { second in
        let apart = Self.gap(frames[first], frames[second])
        return max(apart.across, apart.down)
      }
    }
  }

  /// Whether a link's label has less room between its two boxes than its length and the
  /// clearance at each end. The room is measured along the flow where the boxes are apart
  /// that way, and across it where they sit side by side.
  private static func isCramped(
    _ link: SampleLink,
    between frames: [Rect],
    flowsDown: Bool,
  ) -> Bool {
    guard link.label != .zero, link.from != link.to else {
      return false
    }

    let apart = gap(frames[link.from], frames[link.to])
    let along = flowsDown ? apart.down : apart.across
    let aside = flowsDown ? apart.across : apart.down
    let lengthAlong = flowsDown ? link.label.height : link.label.width
    let lengthAside = flowsDown ? link.label.width : link.label.height

    return along > 0
      ? along < lengthAlong + 2 * labelClearance
      : aside < lengthAside + 2 * labelClearance
  }

  /// How many pairs of lines cross away from their ends. Lines from the same box never do.
  private static func crossings(of lines: [(from: Point, to: Point)]) -> Int {
    lines.indices.reduce(0) { sum, first in
      sum + lines.indices.dropFirst(first + 1).count { second in
        cross(lines[first], lines[second])
      }
    }
  }

  /// Whether two lines cross away from their ends.
  private static func cross(
    _ one: (from: Point, to: Point),
    _ other: (from: Point, to: Point),
  ) -> Bool {
    turn(one.from, one.to, other.from) * turn(one.from, one.to, other.to) < 0
      && turn(other.from, other.to, one.from) * turn(other.from, other.to, one.to) < 0
  }

  /// Above zero when the third point lies to one side of the line through the first two,
  /// below zero on the other side, zero on the line.
  private static func turn(
    _ start: Point,
    _ end: Point,
    _ point: Point,
  ) -> Double {
    (end.x - start.x) * (point.y - start.y) - (end.y - start.y) * (point.x - start.x)
  }

  private static func area(holding frames: [Rect]) -> Double {
    var bounds: Rect?
    for frame in frames {
      bounds = bounds?.union(frame) ?? frame
    }
    return bounds.map { $0.size.width * $0.size.height } ?? 0
  }
}
