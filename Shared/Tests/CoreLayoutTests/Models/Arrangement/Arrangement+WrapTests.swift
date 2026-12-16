import CoreGeometry
import CoreLayout
import Testing

/// A rank of more than 8 boxes whose one line would leave a part far wider than 16 by 10 (or,
/// flowing right, far taller than 10 by 16) wraps onto several lines of the same rank, in
/// order, the same gaps apart; what comes after it moves along to make room.
struct ArrangementWrapTests {
  private static let size = Size(width: 120, height: 44)

  private static func boxes(
    _ count: Int,
    container: Int? = nil,
  ) -> [ArrangementBox] {
    Array(repeating: ArrangementBox(size: size, container: container), count: count)
  }

  /// One box, at `first`, linked to each of the `count` boxes after it.
  private static func fan(
    from first: Int,
    count: Int,
  ) -> [ArrangementLink] {
    (first + 1 ... first + count).map { box in
      ArrangementLink(from: first, to: box)
    }
  }

  /// How many of the frames share each start along the flow, in order along it.
  private static func lineCounts(
    _ frames: [Rect],
    flow: ArrangementFlow,
  ) -> [Int] {
    var counts: [Double: Int] = [:]
    for frame in frames {
      counts[flow == .down ? frame.minY : frame.minX, default: 0] += 1
    }
    return counts.keys.sorted().compactMap { counts[$0] }
  }

  /// The frames sorted by line along the flow, then across it, as places in the list.
  private static func readingOrder(
    _ frames: [Rect],
    flow: ArrangementFlow,
  ) -> [Int] {
    frames.indices.sorted { first, second in
      let one = frames[first]
      let two = frames[second]
      return flow == .down
        ? (one.minY, one.minX) < (two.minY, two.minX)
        : (one.minX, one.minY) < (two.minX, two.minY)
    }
  }

  private static func bounds(_ frames: [Rect]) -> Size {
    Size(
      width: (frames.map(\.maxX).max() ?? 0) - (frames.map(\.minX).min() ?? 0),
      height: (frames.map(\.maxY).max() ?? 0) - (frames.map(\.minY).min() ?? 0),
    )
  }

  private static func score(
    _ frames: [Rect],
    _ links: [ArrangementLink],
    flow: ArrangementFlow,
  ) -> LayoutScore {
    LayoutScore(
      frames: frames,
      links: links.map { link in
        SampleLink(from: link.from, to: link.to, label: link.label)
      },
      flowsDown: flow == .down,
    )
  }

  @Test(
    arguments: [
      (30, ArrangementFlow.down, [5, 5, 5, 5, 5, 5]),
      (9, ArrangementFlow.down, [3, 3, 3]),
      (20, ArrangementFlow.right, [5, 5, 5, 5]),
    ],
  )
  func `a box linked to many wraps them onto lines, in order, the gaps kept`(
    count: Int,
    flow: ArrangementFlow,
    lines: [Int],
  ) {
    let links = Self.fan(from: 0, count: count)

    let frames = Arrangement(of: Self.boxes(count + 1), joinedBy: links, flow: flow).frames

    let wrapped = Array(frames.dropFirst())
    #expect(Self.lineCounts(wrapped, flow: flow) == lines)
    #expect(Self.readingOrder(wrapped, flow: flow) == Array(0 ..< count))
    let score = Self.score(frames, links, flow: flow)
    #expect(score.overlaps == 0)
    #expect(score.smallestGap >= 40 - 0.001)
    #expect(score.againstFlow == 0)
  }

  @Test(arguments: [(30, ArrangementFlow.down), (20, .right)])
  func `a wrapped drawing comes out near 16 by 10`(
    count: Int,
    flow: ArrangementFlow,
  ) {
    let frames = Arrangement(
      of: Self.boxes(count + 1),
      joinedBy: Self.fan(from: 0, count: count),
      flow: flow,
    ).frames

    let bounds = Self.bounds(frames)
    let shape = bounds.width / bounds.height
    #expect(shape > 1.6 / 1.5)
    #expect(shape < 1.6 * 1.5)
  }

  @Test(arguments: [ArrangementFlow.down, .right])
  func `a box linked to 8 keeps them in one line`(flow: ArrangementFlow) {
    let frames = Arrangement(
      of: Self.boxes(9),
      joinedBy: Self.fan(from: 0, count: 8),
      flow: flow,
    ).frames

    let across = frames.dropFirst().map { frame in
      flow == .down ? frame.minX : frame.minY
    }
    let step = flow == .down ? 160.0 : 84.0
    #expect(Self.lineCounts(Array(frames.dropFirst()), flow: flow) == [8])
    #expect(across == (0 ..< 8).map { place in
      Double(place) * step
    })
  }

  @Test(arguments: [ArrangementFlow.down, .right])
  func `a long rank with a box that links on keeps one line`(flow: ArrangementFlow) {
    let links = Self.fan(from: 0, count: 30) + [ArrangementLink(from: 1, to: 31)]

    let frames = Arrangement(of: Self.boxes(32), joinedBy: links, flow: flow).frames

    #expect(Self.lineCounts(Array(frames[1 ... 30]), flow: flow) == [30])
    let rankEnd = frames[1 ... 30].map { flow == .down ? $0.maxY : $0.maxX }.max() ?? 0
    #expect((flow == .down ? frames[31].minY : frames[31].minX) >= rankEnd + 40)
  }

  @Test(arguments: [ArrangementFlow.down, .right])
  func `a long last rank fed by two boxes keeps one line`(flow: ArrangementFlow) {
    // Box 0 leads to boxes 1 and 2, which lead to 10 boxes each.
    let links = Self.fan(from: 0, count: 2)
      + (3 ... 22).map { box in
        ArrangementLink(from: box <= 12 ? 1 : 2, to: box)
      }

    let frames = Arrangement(of: Self.boxes(23), joinedBy: links, flow: flow).frames

    #expect(Self.lineCounts(Array(frames[3...]), flow: flow) == [20])
  }

  /// One box over 4, 16, 64 and 15, each box linked to the 4 after its place times 4. Laid out
  /// in one line per rank, no two of its links cross and 1 link passes through a box flowing
  /// down, 16 flowing right.
  @Test(arguments: zip([ArrangementFlow.down, .right], [1, 16]))
  func `a tree adds no crossings and no links through boxes`(
    flow: ArrangementFlow,
    throughBefore: Int,
  ) {
    let links = (1 ..< 100).map { box in
      ArrangementLink(from: (box - 1) / 4, to: box)
    }

    let frames = Arrangement(of: Self.boxes(100), joinedBy: links, flow: flow).frames

    let sampleLinks = links.map { link in
      SampleLink(from: link.from, to: link.to, label: link.label)
    }
    #expect(Self.score(frames, links, flow: flow).crossings == 0)
    #expect(LinkLines.throughBoxes(frames: frames, links: sampleLinks) <= throughBefore)
  }

  @Test
  func `a long chain flowing right stays one line along the flow`() {
    let links = (0 ..< 19).map { box in
      ArrangementLink(from: box, to: box + 1)
    }

    let frames = Arrangement(of: Self.boxes(20), joinedBy: links, flow: .right).frames

    #expect(Set(frames.map(\.minY)).count == 1)
  }

  @Test
  func `a group's boxes wrap inside the group by the same rule`() {
    // Box 0 is the group; box 1 inside it is linked to the 25 after it, all in the group.
    let boxes = [ArrangementBox(size: .zero)] + Self.boxes(26, container: 0)
    let links = Self.fan(from: 1, count: 25)

    let frames = Arrangement(of: boxes, joinedBy: links, flow: .down).frames

    let wrapped = Array(frames[2...])
    #expect(Self.lineCounts(wrapped, flow: .down) == [4, 4, 4, 4, 4, 4, 1])
    #expect(Self.readingOrder(wrapped, flow: .down) == Array(0 ..< 25))
    #expect(frames.dropFirst().allSatisfy { frame in
      frame.minX >= frames[0].minX && frame.maxX <= frames[0].maxX
        && frame.minY >= frames[0].minY && frame.maxY <= frames[0].maxY
    })
    let inside = Array(frames.dropFirst())
    let score = Self.score(
      inside,
      links.map { link in
        ArrangementLink(from: link.from - 1, to: link.to - 1)
      },
      flow: .down,
    )
    #expect(score.overlaps == 0)
    #expect(score.smallestGap >= 40 - 0.001)
  }
}
