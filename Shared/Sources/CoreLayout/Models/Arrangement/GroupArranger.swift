import CoreGeometry

/// Arranges boxes one level at a time: the boxes of each group among themselves first, then
/// the group as one box among its neighbours.
struct GroupArranger {
  private let boxes: [ArrangementBox]
  private let links: [ArrangementLink]
  private let flow: ArrangementFlow
  private let padding: ArrangementPadding

  /// For each box, the groups that hold it, the nearest first.
  private let holders: [[Int]]

  /// For each box, the boxes it holds itself, in the order of the list.
  private let members: [[Int]]

  /// Arranges each level's parts, wrapping a long rank at one reach across the flow, the
  /// same at every level.
  private let arranger: PartArranger

  init(
    boxes: [ArrangementBox],
    links: [ArrangementLink],
    flow: ArrangementFlow,
    padding: ArrangementPadding,
  ) {
    self.boxes = boxes
    self.links = links
    self.flow = flow
    self.padding = padding

    let holders = ContainerChains.holders(of: boxes.map(\.container))
    var members = Array(repeating: [Int](), count: boxes.count)
    for (box, chain) in holders.enumerated() {
      if let group = chain.first {
        members[group].append(box)
      }
    }
    self.holders = holders
    self.members = members

    let room = boxes.indices.filter { members[$0].isEmpty }.reduce(0.0) { sum, box in
      let size = boxes[box].size
      return sum + (size.width + ArrangementMetrics.boxGap) *
        (size.height + ArrangementMetrics.rankGap)
    }
    arranger = PartArranger(flow: flow, wrapReach: RankWrap.reach(forRoom: room, flow: flow))
  }

  /// Every box's frame, the arrangement starting at the origin. In a diagram with a group,
  /// the diagram is arranged a second time with each group's boxes in the order of their
  /// pulls, and that is kept when the straight lines between linked boxes that hold nothing
  /// cross strictly fewer times; with none crossing the first time, there is no second.
  func frames() -> [Rect] {
    let first = arranged(pulls: nil)
    guard members.contains(where: { !$0.isEmpty }) else {
      return first
    }

    let counted = StraightLinks(
      links: links,
      boxCount: boxes.count,
    )
    .betweenLeaves(members: members)
    let firstCrossings = counted.measured(on: first).crossings
    guard firstCrossings > 0 else {
      return first
    }

    let second = arranged(pulls: pulls(on: first))
    return counted.measured(on: second).crossings < firstCrossings ? second : first
  }

  /// The frames arranged, each group's own boxes taken in the order of their pulls when there
  /// are any, then each group's contents mirrored across the flow and each scope's lines
  /// re-ordered where that makes the links cross less.
  private func arranged(pulls: [Double]?) -> [Rect] {
    var within = Array(repeating: Rect(origin: .zero, size: .zero), count: boxes.count)
    _ = place(
      boxes.indices.filter { holders[$0].isEmpty },
      in: nil,
      within: &within,
      pulls: pulls,
    )

    let frames = boxes.indices.map { box in
      var origin = within[box].origin
      for group in holders[box] {
        origin = Point(
          x: origin.x + within[group].minX + padding.left,
          y: origin.y + within[group].minY + padding.top,
        )
      }
      return Rect(origin: origin, size: within[box].size)
    }

    let mirrored = GroupMirror(
      links: links,
      flow: flow,
      padding: padding,
      holders: holders,
      members: members,
    )
    .mirroring(frames)

    return GroupReorder(
      links: links,
      flow: flow,
      padding: padding,
      holders: holders,
      members: members,
    )
    .reordering(mirrored)
  }

  /// For each box in a group, where across the flow the boxes linked to it, or to anything it
  /// holds, from outside its group pull it: the mean of their middles. A box in no group, or
  /// with no such link, keeps its own middle.
  private func pulls(on frames: [Rect]) -> [Double] {
    let ends = StraightLinks(
      links: links,
      boxCount: boxes.count,
    )
    .ends

    return boxes.indices.map { box in
      let outside = linked(to: box, from: ends)
      guard !outside.isEmpty else {
        return flow.middle(of: frames[box])
      }

      let middles = outside.map { other in
        flow.middle(of: frames[other])
      }
      return middles.reduce(0, +) / Double(middles.count)
    }
  }

  /// The far end of each link from a box in a group, or from anything it holds, to a box
  /// outside the group: not the group, nothing it holds, nothing that holds it.
  private func linked(
    to box: Int,
    from ends: [LinkEnds],
  ) -> [Int] {
    guard let group = holders[box].first else {
      return []
    }

    return ends.compactMap { ends in
      let isFromInside = ends.from == box || holders[ends.from].contains(box)
      let isToInside = ends.to == box || holders[ends.to].contains(box)
      guard isFromInside != isToInside else {
        return nil
      }

      let other = isFromInside ? ends.to : ends.from
      let isOutside = other != group
        && !holders[other].contains(group)
        && !holders[group].contains(other)
      return isOutside ? other : nil
    }
  }

  /// Arranges the boxes of one level among themselves, each group among them arranged
  /// inside first, and records each one's frame within the level. Returns the room the
  /// level takes, and where across it the boxes that hold nothing lie. A group's own boxes
  /// are taken in the order of their pulls when there are any, equal pulls in the order of
  /// the list.
  private func place(
    _ listed: [Int],
    in group: Int?,
    within: inout [Rect],
    pulls: [Double]?,
  ) -> GroupContents {
    let level = ordered(listed, in: group, by: pulls)
    var sizes: [Size] = []
    var spans: [ClosedRange<Double>] = []
    for box in level {
      guard !members[box].isEmpty else {
        sizes.append(boxes[box].size)
        spans.append(0 ... across(boxes[box].size))
        continue
      }

      let contents = place(
        members[box],
        in: box,
        within: &within,
        pulls: pulls,
      )
      let start = flow == .down ? padding.left : padding.top
      sizes.append(
        Size(
          width: contents.size.width + padding.left + padding.right,
          height: contents.size.height + padding.top + padding.bottom,
        ),
      )
      spans.append(contents.span.lowerBound + start ... contents.span.upperBound + start)
    }

    let levelLinks = links(of: level, in: group)
    let frames = Arrangement.flat(
      sizes: sizes,
      lines: zip(sizes, spans).map { size, span in
        (span.lowerBound + span.upperBound) / 2 - across(size) / 2
      },
      links: shifted(levelLinks, level: level, sizes: sizes, within: within),
      arranger: arranger,
      isInGroup: group != nil,
    )
    for (box, frame) in zip(level, frames) {
      within[box] = frame
    }

    let starts = zip(frames, spans).map { frame, span in
      (flow == .down ? frame.minX : frame.minY) + span.lowerBound
    }
    let ends = zip(frames, spans).map { frame, span in
      (flow == .down ? frame.minX : frame.minY) + span.upperBound
    }

    return GroupContents(
      size: Size(
        width: frames.map(\.maxX).max() ?? 0,
        height: frames.map(\.maxY).max() ?? 0,
      ),
      span: (starts.min() ?? 0) ... (ends.max() ?? 0),
    )
  }

  /// A level's boxes in the order of their pulls, equal pulls in the order given; as given
  /// with no pulls, or at the top level.
  private func ordered(
    _ level: [Int],
    in group: Int?,
    by pulls: [Double]?,
  ) -> [Int] {
    guard let pulls, group != nil else {
      return level
    }

    return level.enumerated()
      .sorted { first, second in
        (pulls[first.element], first.offset) < (pulls[second.element], second.offset)
      }
      .map(\.element)
  }

  /// How far a size reaches across the flow.
  private func across(_ size: Size) -> Double {
    flow == .down ? size.width : size.height
  }

  /// Each link of a level with where on its two boxes its ends lie.
  private func shifted(
    _ levelLinks: [(link: ArrangementLink, ends: (from: Int, to: Int))],
    level: [Int],
    sizes: [Size],
    within: [Rect],
  ) -> [(link: ArrangementLink, shift: LinkShift)] {
    levelLinks.map { levelLink in
      let link = levelLink.link
      let shift = LinkShift(
        from: shift(
          of: levelLink.ends.from,
          on: level[link.from],
          sized: sizes[link.from],
          within: within,
        ),
        to: shift(
          of: levelLink.ends.to,
          on: level[link.to],
          sized: sizes[link.to],
          within: within,
        ),
      )
      return (link: link, shift: shift)
    }
  }

  /// Where across a box of a level a link's end lies, as a share of the box's breadth from
  /// its middle: none for an end on the box itself, else the middle of the box inside it
  /// that the end is, as the box's own boxes are arranged.
  private func shift(
    of end: Int,
    on box: Int,
    sized size: Size,
    within: [Rect],
  ) -> Double {
    let breadth = across(size)
    guard end != box, breadth > 0 else {
      return 0
    }

    let start = flow == .down ? padding.left : padding.top
    var position = start + across(within[end].origin) + across(within[end].size) / 2
    for holder in holders[end] {
      guard holder != box else {
        break
      }

      position += start + across(within[holder].origin)
    }
    return position / breadth - 0.5
  }

  /// How far across the flow a point lies.
  private func across(_ point: Point) -> Double {
    flow == .down ? point.x : point.y
  }

  /// The links between two different boxes of one level, each end a place in the level, with
  /// the boxes each link really joins. A link with an end deeper inside a box of the level
  /// counts as that box's.
  private func links(
    of level: [Int],
    in group: Int?,
  ) -> [(link: ArrangementLink, ends: (from: Int, to: Int))] {
    var places = Array(repeating: Int?.none, count: boxes.count)
    for (place, box) in level.enumerated() {
      places[box] = place
    }

    return links.compactMap { link in
      guard
        let from = member(of: group, holding: link.from).flatMap({ places[$0] }),
        let end = member(of: group, holding: link.to).flatMap({ places[$0] }),
        from != end
      else {
        return nil
      }

      return (
        link: ArrangementLink(from: from, to: end, label: link.label),
        ends: (from: link.from, to: link.to),
      )
    }
  }

  /// The box of a level that is a box, or holds it at any depth; none when the box is not
  /// in the level at all. The level is a group's own boxes, or with no group the boxes that
  /// are in none.
  private func member(
    of group: Int?,
    holding box: Int,
  ) -> Int? {
    guard boxes.indices.contains(box) else {
      return nil
    }

    let chain = [box] + holders[box]
    guard let group else {
      return chain.last
    }
    guard let depth = chain.firstIndex(of: group), depth > 0 else {
      return nil
    }

    return chain[depth - 1]
  }
}

/// The room the boxes of one level take, and from where to where across the flow the boxes
/// among them that hold nothing lie, however deep.
private struct GroupContents {
  var size: Size
  var span: ClosedRange<Double>
}
