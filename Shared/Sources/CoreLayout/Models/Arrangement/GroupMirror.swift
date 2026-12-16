import CoreGeometry

/// Mirrors the contents of groups across the flow, once every frame is placed, where that
/// makes the straight lines between linked boxes cross less, or cross as often and run
/// shorter.
struct GroupMirror {
  private let links: StraightLinks
  private let flow: ArrangementFlow
  private let padding: ArrangementPadding

  /// For each box, the groups that hold it, the nearest first.
  private let holders: [[Int]]

  /// For each box, the boxes it holds itself, in the order of the list.
  private let members: [[Int]]

  /// For each box, every box it holds, however deep, in the order of the list.
  private let held: [[Int]]

  init(
    links: [ArrangementLink],
    flow: ArrangementFlow,
    padding: ArrangementPadding,
    holders: [[Int]],
    members: [[Int]],
  ) {
    self.links = StraightLinks(
      links: links,
      boxCount: holders.count,
    )
    self.flow = flow
    self.padding = padding
    self.holders = holders
    self.members = members

    var held = Array(repeating: [Int](), count: holders.count)
    for (box, chain) in holders.enumerated() {
      for holder in chain {
        held[holder].append(box)
      }
    }
    self.held = held
  }

  /// The frames with each group's contents mirrored where that gains. Groups are visited
  /// once each, the shallowest first and then in the order of the list; a group inside a
  /// mirrored one moves whole, without being mirrored itself.
  func mirroring(_ frames: [Rect]) -> [Rect] {
    let groups = members.indices.filter { !members[$0].isEmpty }.sorted(by: isVisited)

    var kept = frames
    var cost = MirrorCost(of: kept, links: links)
    for group in groups {
      let mirrored = mirror(group, in: kept)
      let mirroredCost = MirrorCost(of: mirrored, links: links)
      if mirroredCost.isLower(than: cost) {
        kept = mirrored
        cost = mirroredCost
      }
    }

    return kept
  }

  /// Whether one group is visited before another: the shallower first, then the earlier.
  private func isVisited(
    _ group: Int,
    before other: Int,
  ) -> Bool {
    (holders[group].count, group) < (holders[other].count, other)
  }

  /// The frames with a group's own boxes reflected across the flow within its padding, each
  /// carrying everything it holds by the same amount.
  private func mirror(
    _ group: Int,
    in frames: [Rect],
  ) -> [Rect] {
    let inner = range(of: frames[group].insetBy(padding))

    var mirrored = frames
    for member in members[group] {
      let span = range(of: frames[member])
      let shift = inner.lowerBound + inner.upperBound - span.upperBound - span.lowerBound
      for box in [member] + held[member] {
        mirrored[box] = flow == .down
          ? frames[box].offsetBy(horizontal: shift, vertical: 0)
          : frames[box].offsetBy(horizontal: 0, vertical: shift)
      }
    }

    return mirrored
  }

  /// From where to where across the flow a frame lies.
  private func range(of frame: Rect) -> ClosedRange<Double> {
    flow == .down ? frame.minX ... frame.maxX : frame.minY ... frame.maxY
  }
}

extension Rect {
  /// The rectangle with the padding taken off each side.
  func insetBy(_ padding: ArrangementPadding) -> Rect {
    Rect(
      x: minX + padding.left,
      y: minY + padding.top,
      width: size.width - padding.left - padding.right,
      height: size.height - padding.top - padding.bottom,
    )
  }
}

/// How well frames lie for their links: how many pairs of straight lines between linked
/// frames cross, and how long the lines are in all.
private struct MirrorCost {
  private let measure: StraightLinesMeasure

  init(
    of frames: [Rect],
    links: StraightLinks,
  ) {
    measure = links.measured(on: frames)
  }

  /// Whether this cost is lower: fewer crossings, or as many and shorter by more than
  /// `ArrangementMetrics.mirrorShortening`.
  func isLower(than other: MirrorCost) -> Bool {
    guard measure.crossings == other.measure.crossings else {
      return measure.crossings < other.measure.crossings
    }

    return measure.length < other.measure.length - ArrangementMetrics.mirrorShortening
  }
}
