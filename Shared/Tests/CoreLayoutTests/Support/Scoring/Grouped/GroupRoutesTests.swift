import CoreGeometry
import CoreLayout
import Testing

struct GroupRoutesTests {
  private static let group = Rect(x: 200, y: 0, width: 300, height: 200)
  private static let member = Rect(x: 220, y: 80, width: 100, height: 40)
  private static let before = Rect(x: 0, y: 80, width: 100, height: 40)
  private static let after = Rect(x: 600, y: 80, width: 100, height: 40)
  private static let frames = [group, member, before, after]
  private static let containers: [Int?] = [nil, 0, nil, nil]

  private static func count(
    _ link: SampleLink,
    along points: [Point],
    frames: [Rect] = frames,
    containers: [Int?] = containers,
  ) -> Int {
    GroupRoutes.throughOtherGroups(
      frames: frames,
      containers: containers,
      links: [link],
      routes: [Route(points: points, labelPoint: points[0])],
    )
  }

  @Test
  func `a route between two boxes outside a group that runs through it counts`() {
    let link = SampleLink(from: 2, to: 3, label: .zero)

    #expect(Self.count(link, along: [Point(x: 100, y: 100), Point(x: 600, y: 100)]) == 1)
  }

  @Test
  func `a route that goes round the group does not count`() {
    let link = SampleLink(from: 2, to: 3, label: .zero)
    let round = [
      Point(x: 100, y: 100),
      Point(x: 150, y: 100),
      Point(x: 150, y: 250),
      Point(x: 650, y: 250),
      Point(x: 650, y: 120),
    ]

    #expect(Self.count(link, along: round) == 0)
  }

  @Test
  func `a route along a group's border does not count`() {
    let link = SampleLink(from: 2, to: 3, label: .zero)
    let along = [Point(x: 100, y: 200), Point(x: 600, y: 200)]

    #expect(Self.count(link, along: along) == 0)
  }

  @Test(arguments: [(1, 3), (3, 1), (2, 0), (0, 3)])
  func `a route with an end in the group, or on it, does not count`(
    from: Int,
    end: Int,
  ) {
    let link = SampleLink(from: from, to: end, label: .zero)

    #expect(Self.count(link, along: [Point(x: 100, y: 100), Point(x: 600, y: 100)]) == 0)
  }

  @Test
  func `a route into a group inside a group counts neither, and one past the inner counts it`() {
    let inner = Rect(x: 210, y: 40, width: 150, height: 120)
    let frames = [
      Self.group,
      inner,
      Self.member,
      Self.before,
      Rect(x: 380, y: 80, width: 100, height: 40),
    ]
    let containers: [Int?] = [nil, 0, 1, nil, 0]
    let line = [Point(x: 100, y: 100), Point(x: 380, y: 100)]

    let into = Self.count(
      SampleLink(from: 3, to: 2, label: .zero),
      along: line,
      frames: frames,
      containers: containers,
    )
    let past = Self.count(
      SampleLink(from: 3, to: 4, label: .zero),
      along: line,
      frames: frames,
      containers: containers,
    )

    #expect(into == 0)
    #expect(past == 1)
  }
}
