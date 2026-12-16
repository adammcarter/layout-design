import CoreGeometry
import CoreLayout
import Testing

struct RouteScoreTests {
  /// Three boxes in a row, 100 apart, and one under the middle one.
  private static let frames = [
    Rect(x: 0, y: 0, width: 100, height: 40),
    Rect(x: 200, y: 0, width: 100, height: 40),
    Rect(x: 400, y: 0, width: 100, height: 40),
    Rect(x: 200, y: 200, width: 100, height: 40),
  ]

  private static let label = Size(width: 60, height: 22)

  private static func link(
    _ from: Int,
    _ to: Int,
    label: Size = .zero,
  ) -> SampleLink {
    SampleLink(from: from, to: to, label: label)
  }

  private static func route(
    _ corners: [(Double, Double)],
    label: (Double, Double)? = nil,
  ) -> Route {
    let points = corners.map { corner in
      Point(x: corner.0, y: corner.1)
    }
    let spot = label.map { spot in
      Point(x: spot.0, y: spot.1)
    }

    return Route(points: points, labelPoint: spot ?? points[0])
  }

  private static func score(
    _ links: [SampleLink],
    _ routes: [Route],
  ) -> RouteScore {
    RouteScore(frames: frames, links: links, routes: routes)
  }

  @Test
  func `routes that keep to themselves score nothing but their bends and length`() {
    let score = Self.score(
      [Self.link(0, 1), Self.link(1, 3)],
      [
        Self.route([(100, 20), (200, 20)]),
        Self.route([(250, 40), (250, 120), (260, 120), (260, 200)]),
      ],
    )

    #expect(
      score == RouteScore(
        throughBoxes: 0,
        sharedStretches: 0,
        labelsOverLabels: 0,
        labelsOverBoxes: 0,
        labelsOverLines: 0,
        crossings: 0,
        bends: 2,
        length: 270,
      ),
    )
  }

  @Test
  func `a route through a box that is not one of its ends is counted once for each box`() {
    let straight = Self.score([Self.link(0, 2)], [Self.route([(100, 20), (400, 20)])])
    let round = Self.score(
      [Self.link(0, 2)],
      [Self.route([(50, 40), (50, 80), (450, 80), (450, 40)])],
    )
    let ownEnds = Self.score([Self.link(0, 1)], [Self.route([(50, 20), (250, 20)])])

    #expect(straight.throughBoxes == 1)
    #expect(round.throughBoxes == 0)
    #expect(ownEnds.throughBoxes == 0)
  }

  @Test
  func `two routes on the same line are counted as a pair, however many stretches they share`() {
    let links = [Self.link(1, 3), Self.link(1, 3), Self.link(0, 1)]
    let down = Self.route([(250, 40), (250, 120), (270, 120), (270, 200)])
    let apart = Self.route([(230, 40), (230, 200)])
    let across = Self.route([(100, 20), (200, 20)])

    #expect(Self.score(links, [down, down, across]).sharedStretches == 1)
    #expect(Self.score(links, [down, apart, across]).sharedStretches == 0)
    #expect(Self.score(links, [down, down, down]).sharedStretches == 3)
  }

  @Test
  func `routes that cross are counted as a pair; routes that only touch are not`() {
    let links = [Self.link(0, 2), Self.link(1, 3)]
    let over = Self.route([(50, 40), (50, 100), (450, 100), (450, 40)])
    let down = Self.route([(250, 40), (250, 200)])
    let short = Self.route([(250, 40), (250, 100)])

    #expect(Self.score(links, [over, down]).crossings == 1)
    #expect(Self.score(links, [over, short]).crossings == 0)
  }

  @Test
  func `labels over each other, over a box and over another route's line are each counted`() {
    let links = [Self.link(0, 1, label: Self.label), Self.link(1, 3, label: Self.label)]
    let across = [(100.0, 20.0), (200.0, 20.0)]
    let down = [(250.0, 40.0), (250.0, 200.0)]

    let clear = Self.score(
      links,
      [Self.route(across, label: (150, 60)), Self.route(down, label: (250, 120))],
    )
    let together = Self.score(
      links,
      [Self.route(across, label: (240, 110)), Self.route(down, label: (250, 120))],
    )
    let onBox = Self.score(
      links,
      [Self.route(across, label: (120, 20)), Self.route(down, label: (250, 120))],
    )

    #expect(clear.labelsOverLabels == 0)
    #expect(clear.labelsOverBoxes == 0)
    #expect(clear.labelsOverLines == 0)
    #expect(together.labelsOverLabels == 1)
    #expect(together.labelsOverLines == 1)
    #expect(onBox.labelsOverBoxes == 1)
  }

  @Test
  func `a label on its own line, or touching a box, is not counted; no label counts nothing`() {
    let labelled = Self.score(
      [Self.link(0, 1, label: Self.label)],
      [Self.route([(100, 20), (200, 20)], label: (150, 51))],
    )
    let onOwnLine = Self.score(
      [Self.link(1, 3, label: Self.label)],
      [Self.route([(250, 40), (250, 200)], label: (250, 120))],
    )
    let bare = Self.score([Self.link(0, 1)], [Self.route([(100, 20), (200, 20)])])

    #expect(labelled.labelsOverBoxes == 0)
    #expect(onOwnLine.labelsOverLines == 0)
    #expect(bare.labelsOverBoxes == 0)
    #expect(RouteScore.label(of: Self.link(0, 1), on: Self.route([(0, 0), (9, 0)])) == nil)
  }
}
