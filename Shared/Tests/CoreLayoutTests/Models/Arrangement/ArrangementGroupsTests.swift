import CoreGeometry
import CoreLayout
import Testing

struct ArrangementGroupsTests {
  private static let size = Size(width: 120, height: 44)
  private static let padding = ArrangementPadding(top: 40, left: 16, bottom: 16, right: 16)

  private static func box(in container: Int? = nil) -> ArrangementBox {
    ArrangementBox(size: size, container: container)
  }

  private static func group(in container: Int? = nil) -> ArrangementBox {
    ArrangementBox(size: .zero, container: container)
  }

  private static func frames(
    _ boxes: [ArrangementBox],
    _ links: [ArrangementLink] = [],
    flow: ArrangementFlow = .down,
  ) -> [Rect] {
    Arrangement(of: boxes, joinedBy: links, flow: flow, groupPadding: padding).frames
  }

  @Test
  func `a group takes the room of the box inside it and the padding round it`() {
    let frames = Self.frames([Self.group(), Self.box(in: 0)])

    #expect(frames[0] == Rect(x: 0, y: 0, width: 152, height: 100))
    #expect(frames[1] == Rect(x: 16, y: 40, width: 120, height: 44))
  }

  @Test
  func `the boxes of a group are arranged among themselves, inside it`() {
    let links = [ArrangementLink(from: 1, to: 2)]

    let frames = Self.frames([Self.group(), Self.box(in: 0), Self.box(in: 0)], links)

    #expect(frames[0] == Rect(x: 0, y: 0, width: 152, height: 184))
    #expect(frames[1].origin == Point(x: 16, y: 40))
    #expect(frames[2].origin == Point(x: 16, y: 124))
  }

  @Test(arguments: [1, 2])
  func `a link into a group, or onto it, puts the whole group a rank on`(end: Int) {
    let links = [ArrangementLink(from: 0, to: end)]

    let frames = Self.frames([Self.box(), Self.group(), Self.box(in: 1)], links)

    #expect(frames[0] == Rect(x: 16, y: 0, width: 120, height: 44))
    #expect(frames[1] == Rect(x: 0, y: 84, width: 152, height: 100))
    #expect(frames[2].origin == Point(x: 16, y: 124))
  }

  @Test
  func `flowing right, a group sits beside the box that links into it`() {
    let links = [ArrangementLink(from: 0, to: 2)]

    let frames = Self.frames([Self.box(), Self.group(), Self.box(in: 1)], links, flow: .right)

    #expect(frames[0] == Rect(x: 0, y: 40, width: 120, height: 44))
    #expect(frames[1] == Rect(x: 160, y: 0, width: 152, height: 100))
    #expect(frames[2].origin == Point(x: 176, y: 40))
  }

  @Test
  func `a label on a link into a group gets its room before the group`() {
    let links = [ArrangementLink(from: 0, to: 2, label: Size(width: 60, height: 22))]

    let frames = Self.frames([Self.box(), Self.group(), Self.box(in: 1)], links)

    #expect(frames[1].minY == 98)
  }

  @Test
  func `two groups joined by a link between their boxes sit 40 apart`() {
    let boxes = [Self.group(), Self.box(in: 0), Self.group(), Self.box(in: 2)]

    let frames = Self.frames(boxes, [ArrangementLink(from: 1, to: 3)], flow: .right)

    #expect(frames[0] == Rect(x: 0, y: 0, width: 152, height: 100))
    #expect(frames[2] == Rect(x: 192, y: 0, width: 152, height: 100))
    #expect(frames[3].origin == Point(x: 208, y: 40))
  }

  @Test
  func `boxes of a group that link only outside it still sit inside it`() {
    let boxes = [Self.group(), Self.box(in: 0), Self.box(in: 0), Self.box(), Self.box()]
    let links = [ArrangementLink(from: 1, to: 3), ArrangementLink(from: 4, to: 2)]

    let frames = Self.frames(boxes, links)

    for member in [1, 2] {
      #expect(frames[0].minX <= frames[member].minX && frames[member].maxX <= frames[0].maxX)
      #expect(frames[0].minY <= frames[member].minY && frames[member].maxY <= frames[0].maxY)
    }
    #expect(frames[4].maxY < frames[0].minY)
    #expect(frames[3].minY > frames[0].maxY)
  }

  @Test
  func `a group inside a group is arranged first, then the group that holds it`() {
    let frames = Self.frames([Self.group(), Self.group(in: 0), Self.box(in: 1)])

    #expect(frames[0] == Rect(x: 0, y: 0, width: 184, height: 156))
    #expect(frames[1] == Rect(x: 16, y: 40, width: 152, height: 100))
    #expect(frames[2] == Rect(x: 32, y: 80, width: 120, height: 44))
  }

  @Test
  func `a link between a box and a group that holds it is left out`() {
    let boxes = [Self.group(), Self.box(in: 0), Self.box(in: 0)]
    let links = [ArrangementLink(from: 1, to: 0), ArrangementLink(from: 0, to: 2)]

    #expect(Self.frames(boxes, links) == Self.frames(boxes))
  }

  @Test
  func `a group's own size is not used`() {
    let sized = ArrangementBox(size: Size(width: 500, height: 500))

    #expect(Self.frames([sized, Self.box(in: 0)]) == Self.frames([Self.group(), Self.box(in: 0)]))
  }

  @Test(arguments: [[1, 0, nil], [0, 1, 2], [7, -1, nil], [1, 2, 0]] as [[Int?]])
  func `containers that loop, name their own box or name no box are taken as none`(
    containers: [Int?],
  ) {
    let links = [ArrangementLink(from: 0, to: 1), ArrangementLink(from: 1, to: 2)]
    let boxes = containers.map { container in
      Self.box(in: container)
    }

    #expect(Self.frames(boxes, links) == Self.frames([Self.box(), Self.box(), Self.box()], links))
  }

  @Test
  func `a box in a group whose own container loops is still inside that group`() {
    let boxes = [Self.box(in: 1), Self.box(in: 0), Self.box(in: 0)]

    let frames = Self.frames(boxes)

    #expect(frames[0] == Rect(x: 0, y: 0, width: 152, height: 100))
    #expect(frames[2].origin == Point(x: 16, y: 40))
    #expect(frames[1].size == Self.size)
  }

  @Test
  func `with no padding given, a group is as big as what it holds`() {
    let boxes = [Self.group(), Self.box(in: 0)]

    let frames = Arrangement(of: boxes, joinedBy: [], flow: .down).frames

    #expect(frames == [
      Rect(x: 0, y: 0, width: 120, height: 44),
      Rect(x: 0, y: 0, width: 120, height: 44),
    ])
  }

  @Test
  func `flowing right, boxes linked through a group sit in line with the box inside it`() {
    let boxes = [Self.box(), Self.group(), Self.box(in: 1), Self.box()]
    let links = [ArrangementLink(from: 0, to: 2), ArrangementLink(from: 2, to: 3)]

    let frames = Self.frames(boxes, links, flow: .right)

    #expect(frames[1] == Rect(x: 160, y: 0, width: 152, height: 100))
    let tops = [0, 2, 3].map { box in
      frames[box].minY.rounded()
    }
    #expect(tops == [40, 40, 40])
  }

  @Test
  func `boxes linked through a group inside a group sit in line with the boxes inside`() {
    let boxes = [
      Self.box(), Self.group(), Self.group(in: 1), Self.box(in: 2), Self.box(in: 1), Self.box(),
    ]
    let links = [
      ArrangementLink(from: 0, to: 3),
      ArrangementLink(from: 3, to: 4),
      ArrangementLink(from: 4, to: 5),
    ]

    let frames = Self.frames(boxes, links, flow: .right)

    let tops = [0, 3, 4, 5].map { box in
      frames[box].minY.rounded()
    }
    #expect(tops == [80, 80, 80, 80])
    #expect(frames[1].minY == 0)
    #expect(frames[2].minY == 40)
  }

  @Test
  func `flowing down, a group with more padding on one side lines up on the box inside it`() {
    let padding = ArrangementPadding(top: 16, left: 40, bottom: 16, right: 16)
    let boxes = [Self.box(), Self.group(), Self.box(in: 1)]
    let links = [ArrangementLink(from: 0, to: 2)]

    let frames = Arrangement(of: boxes, joinedBy: links, flow: .down, groupPadding: padding)
      .frames

    #expect(frames[0].minX == 40)
    #expect(frames[1].minX == 0)
    #expect(frames[2].minX == 40)
  }

  @Test
  func `a group lines up on the middle of all the boxes inside it`() {
    let boxes = [Self.box(), Self.group(), Self.box(in: 1), Self.box(in: 1), Self.box(in: 1)]
    let links = [
      ArrangementLink(from: 0, to: 1),
      ArrangementLink(from: 2, to: 3),
      ArrangementLink(from: 2, to: 4),
    ]

    let frames = Self.frames(boxes, links, flow: .right)

    #expect([3, 4].map { frames[$0].minY } == [40, 124])
    #expect([0, 2].map { frames[$0].minY } == [82, 82])
  }
}
