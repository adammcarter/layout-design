import CoreGeometry

/// The ways one line of a scope's boxes may lie across the flow, each box carrying whatever
/// it holds. Each order is laid from where the line starts, its gaps kept in sequence; inside
/// a group each order is also slid across within the group's inner range.
struct LineCandidates {
  /// The line's boxes, in order across the flow.
  let line: [Int]

  let flow: ArrangementFlow

  /// For each box, itself and every box it holds, however deep.
  let carried: [[Int]]

  /// For each box, the links from it, or from a box it holds, to a box outside itself: the
  /// links whose ends a slide may bring level across the flow.
  let outward: [[OutwardLink]]

  /// Inside a group, the range across the flow within its padding; none at the top level.
  let room: ClosedRange<Double>?

  /// Hands over every candidate's frames in turn, order by order, each order first where
  /// it is laid.
  func forEach(
    from frames: [Rect],
    _ body: ([Rect]) -> Void,
  ) {
    for order in orders() {
      let laid = laid(order, from: frames)
      for shift in shifts(of: laid) {
        body(slid(laid, by: shift))
      }
    }
  }

  /// Every order of a line of at most `ArrangementMetrics.reorderPermutedLine` boxes; for a
  /// longer one its reversal and each exchange of two neighbours.
  private func orders() -> [[Int]] {
    guard line.count > ArrangementMetrics.reorderPermutedLine else {
      return Self.permutations(of: line)
    }

    var orders = [Array(line.reversed())]
    for place in line.indices.dropLast() {
      var exchanged = line
      exchanged.swapAt(place, place + 1)
      orders.append(exchanged)
    }

    return orders
  }

  /// Every order of the boxes.
  private static func permutations(of boxes: [Int]) -> [[Int]] {
    guard boxes.count > 1 else {
      return [boxes]
    }

    var orders: [[Int]] = []
    for (place, first) in boxes.enumerated() {
      var rest = boxes
      rest.remove(at: place)
      for tail in permutations(of: rest) {
        orders.append([first] + tail)
      }
    }

    return orders
  }

  /// The frames with the line's boxes laid in an order from where the line starts across
  /// the flow, the line's gaps kept in sequence.
  private func laid(
    _ order: [Int],
    from frames: [Rect],
  ) -> [Rect] {
    guard let first = line.first else {
      return frames
    }

    let gaps = zip(line, line.dropFirst()).map { box, next in
      flow.across(frames[next]).lowerBound - flow.across(frames[box]).upperBound
    }

    var laid = frames
    var start = flow.across(frames[first]).lowerBound
    for (place, box) in order.enumerated() {
      let span = flow.across(frames[box])
      for carried in carried[box] {
        laid[carried] = flow.moved(frames[carried], across: start - span.lowerBound)
      }
      start += span.upperBound - span.lowerBound + (place < gaps.count ? gaps[place] : 0)
    }

    return laid
  }

  /// The frames with every box of the line moved across the flow.
  private func slid(
    _ frames: [Rect],
    by shift: Double,
  ) -> [Rect] {
    guard shift != 0 else {
      return frames
    }

    var slid = frames
    for box in line {
      for carried in carried[box] {
        slid[carried] = flow.moved(frames[carried], across: shift)
      }
    }

    return slid
  }

  /// How far a laid line is tried slid, each shift once: not at all; inside a group also to
  /// each of `ArrangementMetrics.reorderSlideStops` of its spare room, and to each shift within the
  /// room that brings a box of the line, or one it holds, level with a box it is linked to
  /// outside itself.
  private func shifts(of laid: [Rect]) -> [Double] {
    let spans = line.map { box in
      flow.across(laid[box])
    }
    guard
      let room,
      let low = spans.map(\.lowerBound).min(),
      let high = spans.map(\.upperBound).max()
    else {
      return [0]
    }

    let slack = ArrangementMetrics.reorderSlack
    let least = room.lowerBound - low
    let most = room.upperBound - high
    guard least <= most + slack else {
      return [0]
    }

    let stops = ArrangementMetrics.reorderSlideStops.map { stop in
      least + (most - least) * stop
    }
    let levels = line.flatMap { box in
      levelling(box, in: laid)
    }

    var shifts = [0.0]
    for shift in stops + levels where shift >= least - slack && shift <= most + slack {
      if !shifts.contains(shift) {
        shifts.append(shift)
      }
    }

    return shifts
  }

  /// The shifts that bring a box, or one it holds, level across the flow with each box it
  /// is linked to outside itself.
  private func levelling(
    _ box: Int,
    in frames: [Rect],
  ) -> [Double] {
    outward[box].map { link in
      flow.middle(of: frames[link.other]) - flow.middle(of: frames[link.mine])
    }
  }
}

/// A link from a box, or from a box it holds, to a box outside it.
struct OutwardLink {
  /// The end inside.
  let mine: Int

  /// The end outside.
  let other: Int

  /// The links with one end among the boxes and the other outside them, in the order given.
  static func links(
    leaving inside: [Int],
    among ends: [LinkEnds],
  ) -> [OutwardLink] {
    let inside = Set(inside)
    return ends.compactMap { ends in
      let isFromInside = inside.contains(ends.from)
      guard isFromInside != inside.contains(ends.to) else {
        return nil
      }

      return isFromInside
        ? OutwardLink(mine: ends.from, other: ends.to)
        : OutwardLink(mine: ends.to, other: ends.from)
    }
  }
}
