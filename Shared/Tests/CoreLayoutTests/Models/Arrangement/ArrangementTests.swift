import CoreGeometry
import CoreLayout
import Testing

struct ArrangementTests {
  private static let size = Size(width: 120, height: 44)
  private static let flows: [ArrangementFlow] = [.down, .right]

  private static func boxes(_ count: Int) -> [ArrangementBox] {
    Array(repeating: ArrangementBox(size: size), count: count)
  }

  private static func link(
    _ from: Int,
    _ to: Int,
    label: Size = .zero,
  ) -> ArrangementLink {
    ArrangementLink(from: from, to: to, label: label)
  }

  private static func score(
    _ arrangement: Arrangement,
    _ links: [ArrangementLink],
    flowsDown: Bool = true,
  ) -> LayoutScore {
    LayoutScore(
      frames: arrangement.frames,
      links: links.map { link in
        SampleLink(from: link.from, to: link.to, label: link.label)
      },
      flowsDown: flowsDown,
    )
  }

  @Test(arguments: flows)
  func `no boxes make no frames`(flow: ArrangementFlow) {
    let arrangement = Arrangement(of: [], joinedBy: [Self.link(0, 1)], flow: flow)

    #expect(arrangement.frames.isEmpty)
  }

  @Test(arguments: flows)
  func `a lone box sits at the origin at its own size`(flow: ArrangementFlow) {
    let arrangement = Arrangement(of: Self.boxes(1), joinedBy: [], flow: flow)

    #expect(arrangement.frames == [Rect(origin: .zero, size: Self.size)])
  }

  @Test
  func `a linked box sits 40 further down, centred on the first`() {
    let boxes = [
      ArrangementBox(size: Self.size),
      ArrangementBox(size: Size(width: 200, height: 60)),
    ]

    let arrangement = Arrangement(of: boxes, joinedBy: [Self.link(0, 1)], flow: .down)

    #expect(
      arrangement.frames == [
        Rect(x: 40, y: 0, width: 120, height: 44),
        Rect(x: 0, y: 84, width: 200, height: 60),
      ],
    )
  }

  @Test
  func `a linked box sits 40 further right, centred on the first`() {
    let boxes = [
      ArrangementBox(size: Self.size),
      ArrangementBox(size: Size(width: 200, height: 60)),
    ]

    let arrangement = Arrangement(of: boxes, joinedBy: [Self.link(0, 1)], flow: .right)

    #expect(
      arrangement.frames == [
        Rect(x: 0, y: 8, width: 120, height: 44),
        Rect(x: 160, y: 0, width: 200, height: 60),
      ],
    )
  }

  @Test(arguments: flows)
  func `each box of a chain sits further along the flow than the one before`(
    flow: ArrangementFlow,
  ) {
    let links = [Self.link(0, 1), Self.link(1, 2), Self.link(2, 3)]

    let frames = Arrangement(of: Self.boxes(4), joinedBy: links, flow: flow).frames

    let starts = frames.map { frame in
      flow == .down ? frame.minY : frame.minX
    }
    #expect(starts == starts.sorted())
    #expect(Set(starts).count == 4)
  }

  @Test(arguments: zip(flows, [54.0, 92.0]))
  func `a label gets its own length between its two boxes and 16 clear at each end`(
    flow: ArrangementFlow,
    gap: Double,
  ) {
    let links = [Self.link(0, 1, label: Size(width: 60, height: 22))]

    let frames = Arrangement(of: Self.boxes(2), joinedBy: links, flow: flow).frames

    let found = flow == .down
      ? frames[1].minY - frames[0].maxY
      : frames[1].minX - frames[0].maxX
    #expect(found == gap)
  }

  @Test(arguments: flows)
  func `links that name a box outside the list, or join a box to itself, change nothing`(
    flow: ArrangementFlow,
  ) {
    let links = [Self.link(0, 1), Self.link(1, 2)]
    let stray = [Self.link(0, 3), Self.link(-1, 1), Self.link(2, 2), Self.link(7, 9)]

    let arrangement = Arrangement(of: Self.boxes(3), joinedBy: links + stray, flow: flow)

    #expect(arrangement == Arrangement(of: Self.boxes(3), joinedBy: links, flow: flow))
    #expect(Self.score(arrangement, links, flowsDown: flow == .down).againstFlow == 0)
  }

  @Test(arguments: [(1, 48.0), (2, 64.0), (3, 80.0)])
  func `links that pass between two boxes of a rank get a lane each, 24 clear of the boxes`(
    lanes: Int,
    gap: Double,
  ) {
    // One box over three, over two wide ones, over one. The middle of the three is linked
    // to the bottom box, past the two wide ones, once for each lane.
    let wide = ArrangementBox(size: Size(width: 320, height: 44))
    let boxes = Self.boxes(4) + [wide, wide] + Self.boxes(1)
    let outer = [
      Self.link(0, 3),
      Self.link(1, 4),
      Self.link(3, 5),
      Self.link(4, 6),
      Self.link(5, 6),
    ]
    let links = [Self.link(0, 1)]
      + Array(repeating: Self.link(0, 2), count: lanes)
      + outer
      + Array(repeating: Self.link(2, 6), count: lanes)

    let frames = Arrangement(of: boxes, joinedBy: links, flow: .down).frames

    let middle = (frames[4].maxX + frames[5].minX) / 2
    #expect(abs(frames[5].minX - frames[4].maxX - gap) < 0.01)
    #expect(abs(frames[2].center.x - middle) < 0.5)
    #expect(abs(frames[6].center.x - middle) < 0.5)
  }

  @Test
  func `a box that only leads to others sits in the rank just before the nearest of them`() {
    let links = [
      Self.link(0, 1),
      Self.link(1, 2),
      Self.link(2, 3),
      Self.link(4, 3),
      Self.link(4, 2),
    ]

    let frames = Arrangement(of: Self.boxes(5), joinedBy: links, flow: .down).frames

    #expect(frames[4].minY == frames[1].minY)
  }

  @Test(arguments: zip(flows, [Size(width: 120, height: 80), Size(width: 200, height: 44)]))
  func `boxes of different depths in one rank are centred on one line`(
    flow: ArrangementFlow,
    deep: Size,
  ) {
    let boxes = Self.boxes(2) + [ArrangementBox(size: deep)]
    let links = [Self.link(0, 1), Self.link(0, 2)]

    let frames = Arrangement(of: boxes, joinedBy: links, flow: flow).frames

    #expect(
      flow == .down
        ? frames[1].center.y == frames[2].center.y
        : frames[1].center.x == frames[2].center.x,
    )
  }

  @Test
  func `a label on a link that passes through a rank gets its room after its link's first rank`() {
    let links = [
      Self.link(0, 1),
      Self.link(1, 2),
      Self.link(0, 2, label: Size(width: 60, height: 22)),
    ]

    let frames = Arrangement(of: Self.boxes(3), joinedBy: links, flow: .down).frames

    #expect(frames.map(\.minY) == [0, 98, 182])
  }

  @Test(
    arguments: [
      (60.0, ArrangementFlow.down, 98.0),
      (72.0, ArrangementFlow.down, 98.0),
      (76.0, ArrangementFlow.down, 124.0),
      (150.0, ArrangementFlow.down, 124.0),
      (150.0, ArrangementFlow.right, 302.0),
    ],
  )
  func `labels side by side with too little room between them get a row each along the flow`(
    width: Double,
    flow: ArrangementFlow,
    start: Double,
  ) {
    let label = Size(width: width, height: 22)
    let links = [Self.link(0, 1, label: label), Self.link(0, 2, label: label)]

    let frames = Arrangement(of: Self.boxes(3), joinedBy: links, flow: flow).frames

    #expect(frames.dropFirst().map { flow == .down ? $0.minY : $0.minX } == [start, start])
  }

  @Test(arguments: flows)
  func `a labelled link from a box to itself, listed first, adds no room and moves no label`(
    flow: ArrangementFlow,
  ) {
    let label = Size(width: 60, height: 22)
    let links = [Self.link(0, 0, label: label), Self.link(0, 1, label: label)]

    let frames = Arrangement(of: Self.boxes(2), joinedBy: links, flow: flow).frames

    #expect(frames == Arrangement(of: Self.boxes(2), joinedBy: [links[1]], flow: flow).frames)
  }

  @Test
  func `two labelled links between the same boxes, one each way, get a row each`() {
    let label = Size(width: 60, height: 22)
    let links = [Self.link(0, 1, label: label), Self.link(1, 0, label: label)]

    let frames = Arrangement(of: Self.boxes(2), joinedBy: links, flow: .down).frames

    #expect(frames.map(\.minY) == [0, 124])
  }

  @Test
  func `rows of labels are as deep as their deepest label, 4 apart`() {
    let links = [
      Self.link(0, 1, label: Size(width: 250, height: 22)),
      Self.link(0, 2, label: Size(width: 250, height: 40)),
      Self.link(0, 3, label: Size(width: 250, height: 30)),
    ]

    let frames = Arrangement(of: Self.boxes(4), joinedBy: links, flow: .down).frames

    #expect(frames.dropFirst().map(\.minY) == [176, 176, 176])
  }

  @Test(arguments: flows)
  func `a link past a box runs straight beside it, 24 clear`(flow: ArrangementFlow) {
    let links = [Self.link(0, 1), Self.link(1, 2), Self.link(0, 2)]

    let frames = Arrangement(of: Self.boxes(3), joinedBy: links, flow: flow).frames

    let middles = frames.map { frame in
      flow == .down ? frame.center.x : frame.center.y
    }
    let edge = flow == .down ? frames[1].maxX : frames[1].maxY
    #expect(abs(middles[0] - (edge + 24)) < 0.5)
    #expect(abs(middles[2] - (edge + 24)) < 0.5)
  }

  @Test
  func `a box sits in the middle of the boxes it leads to`() {
    let links = [Self.link(0, 1), Self.link(0, 2), Self.link(0, 3), Self.link(0, 4)]

    let frames = Arrangement(of: Self.boxes(5), joinedBy: links, flow: .down).frames

    #expect(frames.dropFirst().map(\.minX) == [0, 160, 320, 480])
    #expect(abs(frames[0].center.x - 300) < 0.5)
  }

  @Test
  func `two parts with no link between them sit side by side, 64 apart, when they flow down`() {
    let links = [Self.link(0, 1), Self.link(2, 3)]

    let frames = Arrangement(of: Self.boxes(4), joinedBy: links, flow: .down).frames

    #expect(frames[2].minX == frames[0].maxX + 64)
    #expect(frames[2].minY == frames[0].minY)
    #expect(frames[3].minX == frames[2].minX)
  }

  @Test
  func `two parts with no link between them sit one under the other when they flow right`() {
    let links = [Self.link(0, 1), Self.link(2, 3)]

    let frames = Arrangement(of: Self.boxes(4), joinedBy: links, flow: .right).frames

    #expect(frames[2].minY == frames[0].maxY + 64)
    #expect(frames[2].minX == frames[0].minX)
    #expect(frames[3].minY == frames[2].minY)
  }

  @Test
  func `boxes with no links at all are packed in rows, towards a shape wider than tall`() {
    let frames = Arrangement(of: Self.boxes(6), joinedBy: [], flow: .down).frames

    #expect(
      frames.map(\.origin) == [
        Point(x: 0, y: 0),
        Point(x: 184, y: 0),
        Point(x: 0, y: 108),
        Point(x: 184, y: 108),
        Point(x: 0, y: 216),
        Point(x: 184, y: 216),
      ],
    )
  }

  @Test(arguments: flows)
  func `a link back to the start of a loop runs against the flow, and the rest run with it`(
    flow: ArrangementFlow,
  ) {
    let links = [Self.link(0, 1), Self.link(1, 2), Self.link(2, 0)]

    let arrangement = Arrangement(of: Self.boxes(3), joinedBy: links, flow: flow)

    let starts = arrangement.frames.map { frame in
      flow == .down ? frame.minY : frame.minX
    }
    #expect(starts[0] < starts[1])
    #expect(starts[1] < starts[2])
    #expect(Self.score(arrangement, links, flowsDown: flow == .down).againstFlow == 1)
  }

  @Test
  func `one link drawn against the flow is picked over two`() {
    // The first link is in both loops, so drawing it backwards is the only way to one.
    let links = [Self.link(0, 1), Self.link(1, 2), Self.link(2, 0), Self.link(1, 0)]

    let arrangement = Arrangement(of: Self.boxes(3), joinedBy: links, flow: .down)

    #expect(Self.score(arrangement, links).againstFlow == 1)
  }

  @Test
  func `two links between the same boxes, one each way, leave one against the flow`() {
    let links = [Self.link(0, 1), Self.link(1, 0)]

    let arrangement = Arrangement(of: Self.boxes(2), joinedBy: links, flow: .down)

    #expect(arrangement.frames[0].minY < arrangement.frames[1].minY)
    #expect(Self.score(arrangement, links).againstFlow == 1)
  }
}
