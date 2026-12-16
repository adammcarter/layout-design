import CoreGeometry

/// Re-orders the boxes of each scope of a diagram with groups, once every frame is placed
/// and mirrored, where that makes the straight lines between linked boxes that hold nothing
/// cross less. A scope is the boxes in no group, or the boxes a group holds itself; each box
/// carries whatever it holds.
struct GroupReorder {
  /// The links between two boxes that hold nothing, the only ones whose crossings count.
  private let counted: StraightLinks

  /// For each box, the links from it, or from a box it holds, to a box outside itself, for
  /// the slides that line up linked boxes.
  private let outward: [[OutwardLink]]

  private let flow: ArrangementFlow
  private let padding: ArrangementPadding

  /// For each box, the groups that hold it, the nearest first.
  private let holders: [[Int]]

  /// For each box, the boxes it holds itself, in the order of the list.
  private let members: [[Int]]

  /// For each box, itself and every box it holds, however deep.
  private let carried: [[Int]]

  init(
    links: [ArrangementLink],
    flow: ArrangementFlow,
    padding: ArrangementPadding,
    holders: [[Int]],
    members: [[Int]],
  ) {
    let lining = StraightLinks(
      links: links,
      boxCount: holders.count,
    )
    counted = lining.betweenLeaves(members: members)
    self.flow = flow
    self.padding = padding
    self.holders = holders
    self.members = members

    var carried = holders.indices.map { [$0] }
    for (box, chain) in holders.enumerated() {
      for holder in chain {
        carried[holder].append(box)
      }
    }
    self.carried = carried
    outward = carried.map { inside in
      OutwardLink.links(leaving: inside, among: lining.ends)
    }
  }

  /// The frames with each scope's lines re-ordered where that gains. The scopes are swept in
  /// turn, the top level first and then each group, the shallowest first, until a whole
  /// sweep moves nothing or `ArrangementMetrics.reorderSweeps` have run. A diagram with no
  /// group is left as it is.
  func reordering(_ frames: [Rect]) -> [Rect] {
    let groups = members.indices.filter { !members[$0].isEmpty }
    guard !groups.isEmpty else {
      return frames
    }

    let scopes = [nil] + groups.sorted(by: isVisited).map(Optional.some)
    var state = ReorderState(
      kept: ReorderCandidate(frames: frames, measure: counted.measured(on: frames)),
    )
    for _ in 0 ..< ArrangementMetrics.reorderSweeps {
      guard sweep(scopes, from: &state) else {
        break
      }
    }

    return state.kept.frames
  }

  /// One sweep over the scopes, each line of each scope in turn; whether anything moved. A
  /// line that gained nothing on the frames kept is passed over until they change.
  private func sweep(
    _ scopes: [Int?],
    from state: inout ReorderState,
  ) -> Bool {
    var isMoved = false
    for scope in scopes {
      let own = scope.map { members[$0] } ?? holders.indices.filter { holders[$0].isEmpty }
      var floor = ReorderRule.floor(own, state.kept.frames)
      for line in lines(of: own, in: state.kept.frames) where !state.isSettled(line) {
        let found = best(for: line, among: own, in: scope, floor: floor, beating: state.kept)
        state.keep(found, for: line)
        if found != nil {
          isMoved = true
          floor = ReorderRule.floor(own, state.kept.frames)
        }
      }
    }

    return isMoved
  }

  /// Whether one group is visited before another: the shallower first, then the earlier.
  private func isVisited(
    _ group: Int,
    before other: Int,
  ) -> Bool {
    (holders[group].count, group) < (holders[other].count, other)
  }

  /// A scope's boxes in lines across the flow. Taken in the order of where they start along
  /// the flow, a box joins the first line holding a box that overlaps it along the flow, or
  /// starts a line of its own; each line is in order across the flow.
  private func lines(
    of own: [Int],
    in frames: [Rect],
  ) -> [[Int]] {
    let starting = own.enumerated().sorted { first, second in
      (flow.along(frames[first.element]).lowerBound, first.offset)
        < (flow.along(frames[second.element]).lowerBound, second.offset)
    }

    var lines: [[Int]] = []
    for box in starting.map(\.element) {
      let reach = flow.along(frames[box])
      let place = lines.firstIndex { line in
        line.contains { other in
          Self.isOverlapping(reach, flow.along(frames[other]))
        }
      }
      if let place {
        lines[place].append(box)
      } else {
        lines.append([box])
      }
    }

    return lines.map { line in
      line.enumerated().sorted { first, second in
        (flow.across(frames[first.element]).lowerBound, first.offset)
          < (flow.across(frames[second.element]).lowerBound, second.offset)
      }
      .map(\.element)
    }
  }

  /// The allowed candidate for a line that crosses fewest, the shorter between equals; none
  /// unless it crosses strictly fewer times than the frames kept. Only the crossings of the
  /// lines the line's boxes end are counted afresh, the rest are as on the frames kept.
  private func best(
    for line: [Int],
    among own: [Int],
    in scope: Int?,
    floor: Double,
    beating kept: ReorderCandidate,
  ) -> ReorderCandidate? {
    let room = scope.map { group in
      flow.across(kept.frames[group].insetBy(padding))
    }
    let rule = ReorderRule(
      own: own,
      line: line,
      flow: flow,
      room: room,
      floor: floor,
    )
    let candidates = LineCandidates(
      line: line,
      flow: flow,
      carried: carried,
      outward: outward,
      room: room,
    )

    var moving = MovingLinks(
      counted,
      moving: Set(line.flatMap { carried[$0] }),
      on: kept.frames,
    )
    let keptMoving = moving.measured(on: kept.frames, upTo: .max)?.crossings ?? 0
    let staying = kept.measure.crossings - keptMoving

    var found: ReorderCandidate?
    candidates.forEach(from: kept.frames) { frames in
      let limit = found.map { $0.measure.crossings - staying } ?? keptMoving - 1
      guard var measure = moving.measured(on: frames, upTo: limit) else {
        return
      }

      measure.crossings += staying
      if let found, !Self.isBetter(measure, than: found.measure) {
        return
      }
      guard rule.allows(frames) else {
        return
      }

      found = ReorderCandidate(frames: frames, measure: measure)
    }

    return found
  }

  /// Whether one measure beats another: fewer crossings, or as many and a shorter run.
  private static func isBetter(
    _ measure: StraightLinesMeasure,
    than other: StraightLinesMeasure,
  ) -> Bool {
    guard measure.crossings == other.crossings else {
      return measure.crossings < other.crossings
    }

    return measure.travel < other.travel
  }

  /// Whether two ranges overlap by more than a touch.
  private static func isOverlapping(
    _ range: ClosedRange<Double>,
    _ other: ClosedRange<Double>,
  ) -> Bool {
    range.lowerBound < other.upperBound && other.lowerBound < range.upperBound
  }
}

/// Frames and how their counted links lie on them.
private struct ReorderCandidate {
  let frames: [Rect]
  let measure: StraightLinesMeasure
}

/// The frames kept so far, and the lines that gained nothing on them.
private struct ReorderState {
  private(set) var kept: ReorderCandidate

  /// How many times the frames kept have changed.
  private var changes = 0

  /// For each line that gained nothing, how many changes there had been when it was tried.
  private var settled: [[Int]: Int] = [:]

  init(kept: ReorderCandidate) {
    self.kept = kept
  }

  /// Whether the line gained nothing on the frames kept as they are now.
  func isSettled(_ line: [Int]) -> Bool {
    settled[line] == changes
  }

  /// Keeps what a line found, or notes that it found nothing.
  mutating func keep(
    _ found: ReorderCandidate?,
    for line: [Int],
  ) {
    guard let found else {
      settled[line] = changes
      return
    }

    kept = found
    changes += 1
  }
}

/// What a candidate for one line must keep to: inside a group, every box of the line within
/// the group's inner range; and no two of the scope's boxes nearer than the floor. Only the
/// line's boxes move, so only a pair that holds one of them is checked: the boxes that stay
/// are no nearer than the floor already.
private struct ReorderRule {
  let line: [Int]
  let flow: ArrangementFlow
  let room: ClosedRange<Double>?
  let floor: Double

  /// The scope's boxes that are not in the line.
  let staying: [Int]

  init(
    own: [Int],
    line: [Int],
    flow: ArrangementFlow,
    room: ClosedRange<Double>?,
    floor: Double,
  ) {
    let inLine = Set(line)
    staying = own.filter { box in
      !inLine.contains(box)
    }
    self.line = line
    self.flow = flow
    self.room = room
    self.floor = floor
  }

  /// Whether the candidate's frames keep to the rule.
  func allows(_ frames: [Rect]) -> Bool {
    let slack = ArrangementMetrics.reorderSlack
    if let room {
      let isInside = line.allSatisfy { box in
        let span = flow.across(frames[box])
        return span.lowerBound >= room.lowerBound - slack
          && span.upperBound <= room.upperBound + slack
      }
      guard isInside else {
        return false
      }
    }

    return movingGap(frames) >= floor - slack
  }

  /// The smallest gap between a box of the line and any other box of the scope; infinite
  /// with no such pair.
  private func movingGap(_ frames: [Rect]) -> Double {
    var smallest = Double.infinity
    for (place, box) in line.enumerated() {
      for other in line[(place + 1)...] {
        smallest = min(smallest, frames[box].gap(to: frames[other]))
      }
      for other in staying {
        smallest = min(smallest, frames[box].gap(to: frames[other]))
      }
    }

    return smallest
  }

  /// The floor a scope's boxes keep to on frames: `ArrangementMetrics.reorderGapFloor`, or
  /// the smallest gap between two of them if nearer.
  static func floor(
    _ own: [Int],
    _ frames: [Rect],
  ) -> Double {
    min(ArrangementMetrics.reorderGapFloor, smallestGap(own, frames))
  }

  /// The smallest gap between two of the boxes, across or along whichever way they lie
  /// apart; negative where two overlap, and infinite with fewer than two boxes.
  private static func smallestGap(
    _ boxes: [Int],
    _ frames: [Rect],
  ) -> Double {
    var smallest = Double.infinity
    for (place, box) in boxes.enumerated() {
      for other in boxes[(place + 1)...] {
        smallest = min(smallest, frames[box].gap(to: frames[other]))
      }
    }

    return smallest
  }
}

private extension Rect {
  /// How far apart two frames lie, across or along whichever way they are furthest apart;
  /// negative where they overlap.
  func gap(to other: Rect) -> Double {
    max(
      max(other.minX - maxX, minX - other.maxX),
      max(other.minY - maxY, minY - other.maxY),
    )
  }
}
