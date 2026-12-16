import CoreGeometry
import Testing

struct LayoutScoreTests {
  /// Boxes at the corners of a rectangle: top-left, top-right, bottom-left, bottom-right.
  private static let corners = [
    box(0, 0),
    box(300, 0),
    box(0, 200),
    box(300, 200),
  ]

  private static func box(
    _ x: Double,
    _ y: Double,
  ) -> Rect {
    Rect(x: x, y: y, width: 100, height: 40)
  }

  private static let label = Size(width: 60, height: 22)

  private static func link(
    _ from: Int,
    _ to: Int,
    label: Size = .zero,
  ) -> SampleLink {
    SampleLink(from: from, to: to, label: label)
  }

  @Test(
    arguments: [
      (140.0, 0.0, 0, 40.0),
      (140.0, 100.0, 0, 60.0),
      (100.0, 0.0, 0, 0.0),
      (60.0, 0.0, 1, -40.0),
      (60.0, 30.0, 1, -10.0),
    ],
  )
  func `boxes that lie over each other are counted, and the smallest gap is measured`(
    x: Double,
    y: Double,
    overlaps: Int,
    gap: Double,
  ) {
    let score = LayoutScore(frames: [Self.box(0, 0), Self.box(x, y)], links: [], flowsDown: true)

    #expect(score.overlaps == overlaps)
    #expect(score.smallestGap == gap)
  }

  @Test(
    arguments: [
      ([link(0, 3), link(1, 2)], 1),
      ([link(0, 1), link(2, 3)], 0),
      ([link(0, 3), link(0, 2)], 0),
      ([link(0, 3), link(1, 2), link(2, 1)], 2),
      ([link(0, 3), link(1, 1)], 0),
    ],
  )
  func `links whose straight lines cross are counted; links that share a box never do`(
    links: [SampleLink],
    crossings: Int,
  ) {
    let score = LayoutScore(frames: Self.corners, links: links, flowsDown: true)

    #expect(score.crossings == crossings)
  }

  @Test(
    arguments: [
      (0.0, 78.0, true, 0),
      (0.0, 77.0, true, 1),
      (0.0, -77.0, true, 1),
      (176.0, 0.0, false, 0),
      (175.0, 0.0, false, 1),
      (-176.0, 0.0, false, 0),
      (176.0, 0.0, true, 0),
      (175.0, 0.0, true, 1),
      (0.0, 78.0, false, 0),
      (0.0, 77.0, false, 1),
      (20.0, 10.0, true, 1),
    ],
  )
  func `a label needs its length between its two boxes and 8 clear at each end`(
    x: Double,
    y: Double,
    flowsDown: Bool,
    cramped: Int,
  ) {
    let frames = [Self.box(0, 0), Self.box(x, y)]
    let links = [Self.link(0, 1, label: Self.label)]

    let score = LayoutScore(frames: frames, links: links, flowsDown: flowsDown)

    #expect(score.crampedLabels == cramped)
  }

  @Test
  func `a link with no label, or from a box to itself, is never short of room`() {
    let frames = [Self.box(0, 0), Self.box(0, 50)]
    let links = [Self.link(0, 1), Self.link(0, 0, label: Self.label)]

    let score = LayoutScore(frames: frames, links: links, flowsDown: true)

    #expect(score.crampedLabels == 0)
  }

  @Test(arguments: [[link(0, 1), link(2, 3)], [link(2, 3), link(0, 1)]])
  func `a link that starts on another link's line does not cross it`(links: [SampleLink]) {
    // The third box sits between the first two, so its centre is on the line that joins them.
    let frames = [Self.box(0, 0), Self.box(400, 0), Self.box(200, 0), Self.box(200, 200)]

    let score = LayoutScore(frames: frames, links: links, flowsDown: true)

    #expect(score.crossings == 0)
  }

  @Test(arguments: [(true, 2), (false, 1)])
  func `a link that gets no further along the flow is counted against it`(
    flowsDown: Bool,
    againstFlow: Int,
  ) {
    // Top-left to top-right moves across only; bottom-left to top-left moves back up.
    let links = [Self.link(0, 1), Self.link(2, 0)]

    let score = LayoutScore(frames: Self.corners, links: links, flowsDown: flowsDown)

    #expect(score.againstFlow == againstFlow)
  }

  @Test
  func `the area holds every box, and a link's length runs across plus down`() {
    let score = LayoutScore(
      frames: [Self.box(0, 0), Self.box(300, 200)],
      links: [Self.link(0, 1)],
      flowsDown: true,
    )

    #expect(score.area == 400 * 240)
    #expect(score.length == 500)
  }

  @Test
  func `nothing to place scores nothing`() {
    let score = LayoutScore(frames: [], links: [], flowsDown: true)

    #expect(
      score == LayoutScore(
        overlaps: 0,
        crampedLabels: 0,
        crossings: 0,
        againstFlow: 0,
        smallestGap: .infinity,
        area: 0,
        length: 0,
      ),
    )
  }
}
