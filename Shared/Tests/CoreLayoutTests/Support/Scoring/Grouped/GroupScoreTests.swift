import CoreGeometry
import Testing

struct GroupScoreTests {
  private static let group = Rect(x: 0, y: 0, width: 300, height: 200)
  private static let member = Rect(x: 20, y: 40, width: 100, height: 40)
  private static let apart = Rect(x: 400, y: 40, width: 100, height: 40)

  private static func score(
    _ frames: [Rect],
    _ containers: [Int?],
    _ links: [SampleLink] = [],
    flowsDown: Bool = false,
  ) -> GroupScore {
    GroupScore(frames: frames, containers: containers, links: links, flowsDown: flowsDown)
  }

  @Test
  func `a box inside its group and a box in no group are not outside a group`() {
    let score = Self.score([Self.group, Self.member, Self.apart], [nil, 0, nil])

    #expect(score.outsideGroup == 0)
    #expect(score.overGroups == 0)
  }

  @Test(
    arguments: [
      Rect(x: 250, y: 40, width: 100, height: 40),
      Rect(x: -50, y: 40, width: 100, height: 40),
      Rect(x: 20, y: -10, width: 100, height: 40),
      Rect(x: 20, y: 180, width: 100, height: 40),
      Rect(x: 400, y: 400, width: 100, height: 40),
    ],
  )
  func `a box that does not lie wholly inside its group counts once`(member: Rect) {
    let score = Self.score([Self.group, member], [nil, 0])

    #expect(score.outsideGroup == 1)
    #expect(score.overGroups == 0)
  }

  @Test
  func `a box in a group inside a group is held to the nearer group`() {
    let outer = Rect(x: 0, y: 0, width: 500, height: 400)
    let inner = Rect(x: 20, y: 40, width: 200, height: 200)
    let box = Rect(x: 300, y: 60, width: 100, height: 40)

    let score = Self.score([outer, inner, box], [nil, 0, 1])

    #expect(score.outsideGroup == 1)
  }

  @Test
  func `a box over a group it is not in counts as over it`() {
    let over = Rect(x: 250, y: 40, width: 100, height: 40)

    let score = Self.score([Self.group, Self.member, over], [nil, 0, nil])

    #expect(score.overGroups == 1)
    #expect(score.smallestGroupGap == -50)
    #expect(score.outsideGroup == 0)
  }

  @Test
  func `two groups over each other count once`() {
    let second = Rect(x: 250, y: 0, width: 300, height: 200)
    let other = Rect(x: 430, y: 40, width: 100, height: 40)

    let score = Self.score([Self.group, Self.member, second, other], [nil, 0, nil, 2])

    #expect(score.overGroups == 1)
  }

  @Test
  func `a group and what it holds, however deep, are not over each other`() {
    let outer = Rect(x: 0, y: 0, width: 500, height: 400)
    let inner = Rect(x: 20, y: 40, width: 200, height: 200)
    let box = Rect(x: 40, y: 80, width: 100, height: 40)

    let score = Self.score([outer, inner, box], [nil, 0, 1])

    #expect(score.overGroups == 0)
    #expect(score.outsideGroup == 0)
    #expect(score.smallestGroupGap == .infinity)
  }

  @Test
  func `a box that only touches a group is not over it`() {
    let touching = Rect(x: 300, y: 40, width: 100, height: 40)

    let score = Self.score([Self.group, Self.member, touching], [nil, 0, nil])

    #expect(score.overGroups == 0)
    #expect(score.smallestGroupGap == 0)
  }

  @Test
  func `the gap to a group is the wider of the gap across and the gap down`() {
    let below = Rect(x: 340, y: 300, width: 100, height: 40)

    let score = Self.score([Self.group, Self.member, below], [nil, 0, nil])

    #expect(score.smallestGroupGap == 100)
  }

  @Test
  func `with no group there is nothing to count and the boxes are scored as they are`() {
    let frames = [Self.member, Self.apart]
    let links = [SampleLink(from: 0, to: 1, label: Size(width: 60, height: 22))]

    let score = Self.score(frames, [nil, nil], links)

    #expect(score.outsideGroup == 0)
    #expect(score.overGroups == 0)
    #expect(score.smallestGroupGap == .infinity)
    #expect(score.groupLinksAgainstFlow == 0)
    #expect(score.boxes == LayoutScore(frames: frames, links: links, flowsDown: false))
  }

  @Test(arguments: [(2, 0, 1), (0, 2, 0), (1, 2, 0)])
  func `a link with a group at an end counts when it points against the flow`(
    from: Int,
    end: Int,
    count: Int,
  ) {
    let links = [SampleLink(from: from, to: end, label: .zero)]

    let score = Self.score([Self.group, Self.member, Self.apart], [nil, 0, nil], links)

    #expect(score.groupLinksAgainstFlow == count)
  }

  @Test
  func `the boxes that hold nothing are scored without the groups and the links onto them`() {
    let label = Size(width: 60, height: 22)
    let links = [
      SampleLink(from: 2, to: 0, label: .zero),
      SampleLink(from: 1, to: 2, label: label),
    ]

    let score = Self.score([Self.group, Self.member, Self.apart], [nil, 0, nil], links)

    #expect(
      score.boxes == LayoutScore(
        frames: [Self.member, Self.apart],
        links: [SampleLink(from: 0, to: 1, label: label)],
        flowsDown: false,
      ),
    )
  }

  @Test
  func `the area takes in the groups`() {
    let score = Self.score([Self.group, Self.member, Self.apart], [nil, 0, nil])

    #expect(score.area == 500 * 200)
  }

  @Test
  func `containers that loop, name their own box or name no box end the list of holders`() {
    #expect(GroupTree.holders(of: [1, 0, 2, 9, nil, 4]) == [[1], [0], [], [], [], [4]])
    #expect(GroupTree.holders(of: [nil, 0, 1]) == [[], [0], [1, 0]])
  }
}
