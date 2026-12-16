import CoreGeometry

extension GroupScore {
  /// The give in every comparison, in points: less than anyone can see.
  private static let give = 0.5

  /// Counts a placement: a frame for every box and group, the group that holds each, and
  /// the links, each end a place in the list.
  init(
    frames: [Rect],
    containers: [Int?],
    links: [SampleLink],
    flowsDown: Bool,
  ) {
    let holders = GroupTree.holders(of: containers)
    let isGroup = GroupTree.isGroup(holders: holders)
    let gaps = Self.strangerGaps(frames: frames, holders: holders, isGroup: isGroup)
    let outside = frames.indices.count { box in
      guard let group = holders[box].first else {
        return false
      }

      return !Self.holds(frames[group], frames[box])
    }
    let against = links.count { link in
      guard
        frames.indices.contains(link.from),
        frames.indices.contains(link.to),
        link.from != link.to,
        isGroup[link.from] || isGroup[link.to]
      else {
        return false
      }

      let from = frames[link.from].center
      let end = frames[link.to].center
      return flowsDown ? end.y <= from.y : end.x <= from.x
    }

    self.init(
      outsideGroup: outside,
      overGroups: gaps.count { $0 < -Self.give },
      smallestGroupGap: gaps.min() ?? .infinity,
      groupLinksAgainstFlow: against,
      area: Self.area(holding: frames),
      boxes: Self.boxes(frames: frames, isGroup: isGroup, links: links, flowsDown: flowsDown),
    )
  }

  /// The gap between each group and each box or group that is neither inside it nor holds
  /// it; a pair of groups is taken once.
  private static func strangerGaps(
    frames: [Rect],
    holders: [[Int]],
    isGroup: [Bool],
  ) -> [Double] {
    var gaps: [Double] = []
    for group in frames.indices where isGroup[group] {
      for other in frames.indices where other != group {
        let isKin = holders[other].contains(group) || holders[group].contains(other)
        let isTakenAlready = isGroup[other] && other < group
        guard !isKin, !isTakenAlready else {
          continue
        }

        gaps.append(gap(between: frames[group], and: frames[other]))
      }
    }

    return gaps
  }

  /// The gap between two frames, across or down, whichever is the wider; below zero when
  /// they overlap.
  private static func gap(
    between first: Rect,
    and second: Rect,
  ) -> Double {
    max(
      max(second.minX - first.maxX, first.minX - second.maxX),
      max(second.minY - first.maxY, first.minY - second.maxY),
    )
  }

  /// Whether the inner frame lies wholly within the outer one.
  private static func holds(
    _ outer: Rect,
    _ inner: Rect,
  ) -> Bool {
    outer.minX - give <= inner.minX && inner.maxX <= outer.maxX + give
      && outer.minY - give <= inner.minY && inner.maxY <= outer.maxY + give
  }

  private static func area(holding frames: [Rect]) -> Double {
    guard
      let minX = frames.map(\.minX).min(),
      let maxX = frames.map(\.maxX).max(),
      let minY = frames.map(\.minY).min(),
      let maxY = frames.map(\.maxY).max()
    else {
      return 0
    }

    return (maxX - minX) * (maxY - minY)
  }

  /// The score of the boxes that hold nothing, with the links that join two of them.
  private static func boxes(
    frames: [Rect],
    isGroup: [Bool],
    links: [SampleLink],
    flowsDown: Bool,
  ) -> LayoutScore {
    var places: [Int?] = []
    var count = 0
    for box in frames.indices {
      places.append(isGroup[box] ? nil : count)
      count += isGroup[box] ? 0 : 1
    }

    let kept = links.compactMap { link -> SampleLink? in
      guard
        frames.indices.contains(link.from),
        frames.indices.contains(link.to),
        let from = places[link.from],
        let end = places[link.to]
      else {
        return nil
      }

      return SampleLink(from: from, to: end, label: link.label)
    }

    return LayoutScore(
      frames: frames.indices.filter { !isGroup[$0] }.map { frames[$0] },
      links: kept,
      flowsDown: flowsDown,
    )
  }
}
