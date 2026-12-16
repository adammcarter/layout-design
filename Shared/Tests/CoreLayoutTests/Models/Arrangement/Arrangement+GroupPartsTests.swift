import CoreGeometry
import CoreLayout
import Testing

/// Inside a group, parts that no link joins are laid in lines across the flow, a line ending
/// before it passes 720 across, and the lines follow one another along the flow, 64 apart.
struct ArrangementGroupPartsTests {
  private static let size = Size(width: 120, height: 44)
  private static let padding = ArrangementPadding(top: 40, left: 16, bottom: 16, right: 16)

  private static func box(
    in container: Int? = nil,
    width: Double = 120,
    height: Double = 44,
  ) -> ArrangementBox {
    ArrangementBox(size: Size(width: width, height: height), container: container)
  }

  private static func group(in container: Int? = nil) -> ArrangementBox {
    ArrangementBox(size: .zero, container: container)
  }

  /// A group, first in the list, then the given number of boxes in it that no link joins.
  private static func group(holding count: Int) -> [ArrangementBox] {
    [group()] + Array(repeating: box(in: 0), count: count)
  }

  private static func frames(
    _ boxes: [ArrangementBox],
    _ links: [ArrangementLink] = [],
    flow: ArrangementFlow,
  ) -> [Rect] {
    let frames = Arrangement(of: boxes, joinedBy: links, flow: flow, groupPadding: padding)
      .frames
    return frames.map { frame in
      Rect(
        x: frame.minX.rounded(),
        y: frame.minY.rounded(),
        width: frame.size.width.rounded(),
        height: frame.size.height.rounded(),
      )
    }
  }

  // MARK: - A1: one line across the flow

  /// Green today for one box only.
  @Test(arguments: [1, 2, 3, 4])
  func `flowing down, boxes in a group that no link joins sit side by side, 64 apart`(
    count: Int,
  ) {
    let frames = Self.frames(Self.group(holding: count), flow: .down)

    let width = Double(count) * 120 + Double(count - 1) * 64
    #expect(frames[0] == Rect(x: 0, y: 0, width: width + 32, height: 100))
    let expected = (0 ..< count).map { place in
      Point(x: 16 + Double(place) * 184, y: 40)
    }
    #expect(frames.dropFirst().map(\.origin) == expected)
  }

  /// Green today for one and two boxes, which today's packing already stacks.
  @Test(arguments: [1, 2, 3, 4])
  func `flowing right, boxes in a group that no link joins sit one above another`(
    count: Int,
  ) {
    let frames = Self.frames(Self.group(holding: count), flow: .right)

    let height = Double(count) * 44 + Double(count - 1) * 64
    #expect(frames[0] == Rect(x: 0, y: 0, width: 152, height: height + 56))
    let expected = (0 ..< count).map { place in
      Point(x: 16, y: 40 + Double(place) * 108)
    }
    #expect(frames.dropFirst().map(\.origin) == expected)
  }

  /// Green today flowing down, where today's packing already puts them side by side.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `groups in a group that no link joins are laid across the flow too`(
    flow: ArrangementFlow,
  ) {
    let boxes = [
      Self.group(),
      Self.group(in: 0),
      Self.box(in: 1),
      Self.group(in: 0),
      Self.box(in: 3),
    ]

    let frames = Self.frames(boxes, flow: flow)

    #expect(frames[1] == Rect(x: 16, y: 40, width: 152, height: 100))
    if flow == .down {
      #expect(frames[0] == Rect(x: 0, y: 0, width: 400, height: 156))
      #expect(frames[3] == Rect(x: 232, y: 40, width: 152, height: 100))
    } else {
      #expect(frames[0] == Rect(x: 0, y: 0, width: 184, height: 320))
      #expect(frames[3] == Rect(x: 16, y: 204, width: 152, height: 100))
    }
  }

  /// Parts follow the order of each part's first box. Green today flowing right.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `parts in a group keep the order of their first boxes across the flow`(
    flow: ArrangementFlow,
  ) {
    let boxes = Self.group(holding: 4)
    let links = [ArrangementLink(from: 2, to: 4)]

    let frames = Self.frames(boxes, links, flow: flow)

    if flow == .down {
      #expect(frames[0] == Rect(x: 0, y: 0, width: 520, height: 184))
      #expect(frames[1].origin == Point(x: 16, y: 40))
      #expect(frames[2].origin == Point(x: 200, y: 40))
      #expect(frames[4].origin == Point(x: 200, y: 124))
      #expect(frames[3].origin == Point(x: 384, y: 40))
    } else {
      #expect(frames[0] == Rect(x: 0, y: 0, width: 312, height: 316))
      #expect(frames[1].origin == Point(x: 16, y: 40))
      #expect(frames[2].origin == Point(x: 16, y: 148))
      #expect(frames[4].origin == Point(x: 176, y: 148))
      #expect(frames[3].origin == Point(x: 16, y: 256))
    }
  }

  // MARK: - A2: a line ends before it passes 720 across the flow

  @Test
  func `flowing down, four boxes fill a line and a fifth starts the next, 64 below`() {
    let frames = Self.frames(Self.group(holding: 5), flow: .down)

    #expect(frames[0] == Rect(x: 0, y: 0, width: 704, height: 208))
    #expect(frames.dropFirst().map(\.origin) == [
      Point(x: 16, y: 40),
      Point(x: 200, y: 40),
      Point(x: 384, y: 40),
      Point(x: 568, y: 40),
      Point(x: 16, y: 148),
    ])
  }

  @Test
  func `flowing right, seven boxes fill a line and an eighth starts the next, 64 on`() {
    let frames = Self.frames(Self.group(holding: 8), flow: .right)

    #expect(frames[0] == Rect(x: 0, y: 0, width: 336, height: 748))
    let firstLine = (0 ..< 7).map { place in
      Point(x: 16, y: 40 + Double(place) * 108)
    }
    #expect(frames.dropFirst().map(\.origin) == firstLine + [Point(x: 200, y: 40)])
  }

  /// Two parts 328 across make a line exactly 720 long, which fits; 329 make 722, which does
  /// not, and the second part starts the next line with the box after it.
  @Test(arguments: [328.0, 329.0])
  func `flowing down, a line as long as 720 fits and a longer one breaks`(breadth: Double) {
    let boxes = [
      Self.group(),
      Self.box(in: 0, width: breadth),
      Self.box(in: 0, width: breadth),
      Self.box(in: 0),
    ]

    let frames = Self.frames(boxes, flow: .down)

    #expect(frames[1].origin == Point(x: 16, y: 40))
    if breadth == 328 {
      #expect(frames[2].origin == Point(x: 408, y: 40))
      #expect(frames[3].origin == Point(x: 16, y: 148))
      #expect(frames[0] == Rect(x: 0, y: 0, width: 752, height: 208))
    } else {
      #expect(frames[2].origin == Point(x: 16, y: 148))
      #expect(frames[3].origin == Point(x: 409, y: 148))
      #expect(frames[0] == Rect(x: 0, y: 0, width: 545, height: 208))
    }
  }

  /// The same limit flowing right, on the parts' heights.
  @Test(arguments: [328.0, 329.0])
  func `flowing right, a line as long as 720 fits and a longer one breaks`(breadth: Double) {
    let boxes = [
      Self.group(),
      Self.box(in: 0, height: breadth),
      Self.box(in: 0, height: breadth),
      Self.box(in: 0),
    ]

    let frames = Self.frames(boxes, flow: .right)

    #expect(frames[1].origin == Point(x: 16, y: 40))
    if breadth == 328 {
      #expect(frames[2].origin == Point(x: 16, y: 432))
      #expect(frames[3].origin == Point(x: 200, y: 40))
      #expect(frames[0] == Rect(x: 0, y: 0, width: 336, height: 776))
    } else {
      #expect(frames[2].origin == Point(x: 200, y: 40))
      #expect(frames[3].origin == Point(x: 200, y: 433))
      #expect(frames[0] == Rect(x: 0, y: 0, width: 336, height: 493))
    }
  }

  @Test
  func `flowing down, a part wider than a line has a line to itself`() {
    let boxes = [
      Self.group(),
      Self.box(in: 0),
      Self.box(in: 0),
      Self.box(in: 0, width: 800),
      Self.box(in: 0),
      Self.box(in: 0),
    ]

    let frames = Self.frames(boxes, flow: .down)

    #expect(frames[0] == Rect(x: 0, y: 0, width: 832, height: 316))
    #expect(frames.dropFirst().map(\.origin) == [
      Point(x: 16, y: 40),
      Point(x: 200, y: 40),
      Point(x: 16, y: 148),
      Point(x: 16, y: 256),
      Point(x: 200, y: 256),
    ])
  }

  @Test
  func `flowing right, a part taller than a line has a line to itself`() {
    let boxes = [
      Self.group(),
      Self.box(in: 0),
      Self.box(in: 0),
      Self.box(in: 0, height: 800),
      Self.box(in: 0),
      Self.box(in: 0),
    ]

    let frames = Self.frames(boxes, flow: .right)

    #expect(frames[0] == Rect(x: 0, y: 0, width: 520, height: 856))
    #expect(frames.dropFirst().map(\.origin) == [
      Point(x: 16, y: 40),
      Point(x: 16, y: 148),
      Point(x: 200, y: 40),
      Point(x: 384, y: 40),
      Point(x: 384, y: 148),
    ])
  }

  /// The next line starts 64 past the part in the line that reaches furthest along the flow.
  /// How the shorter parts of a line sit along the flow is not pinned here.
  @Test
  func `flowing down, the next line starts 64 below the deepest part of the line before`() {
    let links = [ArrangementLink(from: 1, to: 2)]

    let frames = Self.frames(Self.group(holding: 6), links, flow: .down)

    #expect(frames[0] == Rect(x: 0, y: 0, width: 704, height: 292))
    #expect(frames[1].origin == Point(x: 16, y: 40))
    #expect(frames[2].origin == Point(x: 16, y: 124))
    #expect([3, 4, 5].map { frames[$0].minX } == [200, 384, 568])
    #expect(frames[6].origin == Point(x: 16, y: 232))
  }

  // MARK: - A3: the top level is packed as before

  /// Pins today's frames; green today.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `boxes in no group that no link joins are packed as before`(flow: ArrangementFlow) {
    let boxes = Array(repeating: Self.box(), count: 5)

    let frames = Self.frames(boxes, flow: flow)

    #expect(frames.map(\.origin) == [
      Point(x: 0, y: 0),
      Point(x: 184, y: 0),
      Point(x: 0, y: 108),
      Point(x: 184, y: 108),
      Point(x: 0, y: 216),
    ])
  }

  /// Pins today's frames; green today.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `two boxes in no group that no link joins still stack, whatever the flow`(
    flow: ArrangementFlow,
  ) {
    let frames = Self.frames([Self.box(), Self.box()], flow: flow)

    #expect(frames == [
      Rect(x: 0, y: 0, width: 120, height: 44),
      Rect(x: 0, y: 108, width: 120, height: 44),
    ])
  }

  /// Pins today's frames; green today.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a group and a box in no group that no link joins are packed as before`(
    flow: ArrangementFlow,
  ) {
    let frames = Self.frames([Self.group(), Self.box(in: 0), Self.box()], flow: flow)

    #expect(frames == [
      Rect(x: 0, y: 0, width: 152, height: 100),
      Rect(x: 16, y: 40, width: 120, height: 44),
      Rect(x: 216, y: 0, width: 120, height: 44),
    ])
  }

  // MARK: - A4: the group's size follows, and what lies beyond it

  @Test(arguments: [ArrangementFlow.down, .right])
  func `a box linked from a group of unlinked boxes starts 40 past the group's new size`(
    flow: ArrangementFlow,
  ) {
    let boxes = Self.group(holding: 3) + [Self.box()]
    let links = [ArrangementLink(from: 1, to: 4)]

    let frames = Self.frames(boxes, links, flow: flow)

    if flow == .down {
      #expect(frames[0] == Rect(x: 0, y: 0, width: 520, height: 100))
      #expect(frames[4].minY == 140)
    } else {
      #expect(frames[0] == Rect(x: 0, y: 0, width: 152, height: 316))
      #expect(frames[4].minX == 192)
    }
  }
}
