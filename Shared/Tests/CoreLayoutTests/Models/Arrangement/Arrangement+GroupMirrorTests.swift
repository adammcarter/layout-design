import CoreGeometry
import CoreLayout
import Testing

/// Once every frame is placed, a group's contents are mirrored across the flow, within the
/// group's padding, when that makes the straight lines between linked boxes cross less, or
/// cross as often and run more than 0.5 shorter.
struct ArrangementGroupMirrorTests {
  private static let size = Size(width: 120, height: 44)
  private static let padding = ArrangementPadding(top: 40, left: 16, bottom: 16, right: 16)

  private static func box(in container: Int? = nil) -> ArrangementBox {
    ArrangementBox(size: size, container: container)
  }

  private static func group(in container: Int? = nil) -> ArrangementBox {
    ArrangementBox(size: .zero, container: container)
  }

  private static func link(
    _ from: Int,
    _ end: Int,
  ) -> ArrangementLink {
    ArrangementLink(from: from, to: end)
  }

  /// Frames rounded to whole points, so that a spreader's 87.99999999999999 reads as 88.
  private static func frames(
    _ boxes: [ArrangementBox],
    _ links: [ArrangementLink],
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

  /// Where a frame's middle lies across the flow.
  private static func across(
    _ frame: Rect,
    flow: ArrangementFlow,
  ) -> Double {
    flow == .down ? frame.center.x : frame.center.y
  }

  /// The frames with two of them exchanged.
  private static func exchanging(
    _ first: Int,
    _ second: Int,
    in frames: [Rect],
  ) -> [Rect] {
    var exchanged = frames
    exchanged.swapAt(first, second)
    return exchanged
  }

  // MARK: - Fixtures

  /// A group holding a box `x` that links to two boxes `a` and `b` side by side, so the
  /// group is one part whatever the packing; then two boxes `c` and `d` outside it.
  private static let fan = [group(), box(in: 0), box(in: 0), box(in: 0), box(), box()]

  /// `x` to `a` and `b`; `a` and `b` out to `c` and `d` the other way round from how
  /// today's arranging leaves them, so the two links cross.
  private static let fanCrossed = [link(1, 2), link(1, 3), link(3, 4), link(2, 5)]

  /// The same, `a` to `c` and `b` to `d`: the way round they already lie.
  private static let fanStraight = [link(1, 2), link(1, 3), link(2, 4), link(3, 5)]

  // MARK: - B4(a): a group the wrong way round is mirrored

  @Test(arguments: [ArrangementFlow.down, .right])
  func `a group whose boxes link out the wrong way round has them mirrored`(
    flow: ArrangementFlow,
  ) {
    let straight = Self.frames(Self.fan, Self.fanStraight, flow: flow)

    let crossed = Self.frames(Self.fan, Self.fanCrossed, flow: flow)

    let insides = Self.across(crossed[2], flow: flow) - Self.across(crossed[3], flow: flow)
    let outsides = Self.across(crossed[5], flow: flow) - Self.across(crossed[4], flow: flow)
    #expect(insides * outsides > 0)
    #expect(crossed == Self.exchanging(2, 3, in: straight))
  }

  /// Two boxes no link joins inside the group: flowing down this also needs them side by
  /// side first. Flowing right it needs only the mirror.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a group of unlinked boxes that link out the wrong way round has them mirrored`(
    flow: ArrangementFlow,
  ) {
    let boxes = [Self.group(), Self.box(in: 0), Self.box(in: 0), Self.box(), Self.box()]
    let straight = Self.frames(boxes, [Self.link(1, 3), Self.link(2, 4)], flow: flow)

    let crossed = Self.frames(boxes, [Self.link(2, 3), Self.link(1, 4)], flow: flow)

    let insides = Self.across(crossed[1], flow: flow) - Self.across(crossed[2], flow: flow)
    let outsides = Self.across(crossed[4], flow: flow) - Self.across(crossed[3], flow: flow)
    #expect(insides * outsides > 0)
    #expect(crossed[0] == straight[0])
    #expect(crossed == Self.exchanging(1, 2, in: straight))
  }

  // MARK: - B4(b), B4(c), B3: nothing to gain, nothing moves

  /// Pins today's frames; green today.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a group already the right way round is left as it is`(flow: ArrangementFlow) {
    let frames = Self.frames(Self.fan, Self.fanStraight, flow: flow)

    if flow == .down {
      #expect(frames.map(\.origin) == [
        Point(x: 0, y: 0),
        Point(x: 96, y: 40),
        Point(x: 16, y: 124),
        Point(x: 176, y: 124),
        Point(x: 16, y: 224),
        Point(x: 176, y: 224),
      ])
    } else {
      #expect(frames.map(\.origin) == [
        Point(x: 0, y: 0),
        Point(x: 16, y: 82),
        Point(x: 176, y: 40),
        Point(x: 176, y: 124),
        Point(x: 352, y: 40),
        Point(x: 352, y: 124),
      ])
    }
    #expect(frames[0].size == Size(width: 312, height: 184))
  }

  /// Mirrored or not, links that stay inside the group cross as often and are as long, so
  /// the lopsided contents stay as they are. Pins today's frames; green today.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a group with nothing linked outside it is left as it is`(flow: ArrangementFlow) {
    let boxes = [Self.group(), Self.box(in: 0), Self.box(in: 0), Self.box(in: 0), Self.box(in: 0)]
    let links = [Self.link(1, 2), Self.link(1, 3), Self.link(2, 4)]

    let frames = Self.frames(boxes, links, flow: flow)

    if flow == .down {
      #expect(frames[0] == Rect(x: 0, y: 0, width: 312, height: 268))
      #expect(frames.dropFirst().map(\.origin) == [
        Point(x: 96, y: 40),
        Point(x: 16, y: 124),
        Point(x: 176, y: 124),
        Point(x: 16, y: 208),
      ])
    } else {
      #expect(frames[0] == Rect(x: 0, y: 0, width: 472, height: 184))
      #expect(frames.dropFirst().map(\.origin) == [
        Point(x: 16, y: 82),
        Point(x: 176, y: 40),
        Point(x: 176, y: 124),
        Point(x: 336, y: 40),
      ])
    }
  }

  /// The only link out leaves from the box in the middle, which the mirror does not move,
  /// so nothing is shorter. Pins today's frames; green today.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a group mirrored for no shorter links is left as it is`(flow: ArrangementFlow) {
    let boxes = [Self.group(), Self.box(in: 0), Self.box(in: 0), Self.box(in: 0), Self.box()]
    let links = [Self.link(1, 2), Self.link(1, 3), Self.link(1, 4)]

    let frames = Self.frames(boxes, links, flow: flow)

    if flow == .down {
      #expect(frames.map(\.origin) == [
        Point(x: 0, y: 0),
        Point(x: 96, y: 40),
        Point(x: 16, y: 124),
        Point(x: 176, y: 124),
        Point(x: 96, y: 224),
      ])
    } else {
      #expect(frames.map(\.origin) == [
        Point(x: 0, y: 0),
        Point(x: 16, y: 82),
        Point(x: 176, y: 40),
        Point(x: 176, y: 124),
        Point(x: 352, y: 82),
      ])
    }
  }

  // MARK: - B3: as many crossings, shorter links

  /// `a` links out to `c`, which lies nearer `b`'s side; nothing crosses either way.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a group is mirrored when that brings its links no more crossings and shorter`(
    flow: ArrangementFlow,
  ) {
    let links = [Self.link(1, 2), Self.link(1, 3), Self.link(2, 5), Self.link(4, 5)]

    let frames = Self.frames(Self.fan, links, flow: flow)

    let target = Self.across(frames[5], flow: flow)
    let linked = abs(Self.across(frames[2], flow: flow) - target)
    let unlinked = abs(Self.across(frames[3], flow: flow) - target)
    #expect(linked < unlinked)
    #expect(frames[0].size == Size(width: 312, height: 184))
  }

  // MARK: - B4(d): a group inside is carried whole

  /// `H` holds `x`, a group `I` and `b`; `I` holds four boxes lopsided across the flow,
  /// and its own link out ends on `I` itself, so its own pass has nothing to gain.
  private static let nest = [
    group(),
    box(in: 0),
    group(in: 0),
    box(in: 2),
    box(in: 2),
    box(in: 2),
    box(in: 2),
    box(in: 0),
    box(),
    box(),
  ]

  private static let nestInside = [link(3, 4), link(3, 5), link(4, 6), link(1, 2), link(1, 7)]

  @Test(arguments: [ArrangementFlow.down, .right])
  func `a group inside a mirrored group moves whole, with what it holds unmirrored`(
    flow: ArrangementFlow,
  ) {
    let straightLinks = Self.nestInside + [Self.link(2, 8), Self.link(7, 9)]
    let crossedLinks = Self.nestInside + [Self.link(7, 8), Self.link(2, 9)]
    let straight = Self.frames(Self.nest, straightLinks, flow: flow)

    let crossed = Self.frames(Self.nest, crossedLinks, flow: flow)

    let insides = Self.across(crossed[2], flow: flow) - Self.across(crossed[7], flow: flow)
    let outsides = Self.across(crossed[9], flow: flow) - Self.across(crossed[8], flow: flow)
    #expect(insides * outsides > 0)
    #expect(crossed[0] == straight[0])
    #expect(crossed[2].size == straight[2].size)
    let offsets = [3, 4, 5, 6].map { inner in
      [crossed, straight].map { frames in
        Point(x: frames[inner].minX - frames[2].minX, y: frames[inner].minY - frames[2].minY)
      }
    }
    for pair in offsets {
      #expect(pair[0] == pair[1])
    }
  }

  // MARK: - B5: no group, nothing mirrored

  /// Pins today's frames; green today.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a diagram with no group is arranged as before`(flow: ArrangementFlow) {
    let boxes = Array(repeating: Self.box(), count: 4)
    let links = [Self.link(0, 3), Self.link(1, 2)]

    let frames = Self.frames(boxes, links, flow: flow)

    if flow == .down {
      #expect(frames.map(\.origin) == [
        Point(x: 0, y: 0),
        Point(x: 184, y: 0),
        Point(x: 184, y: 84),
        Point(x: 0, y: 84),
      ])
    } else {
      #expect(frames.map(\.origin) == [
        Point(x: 0, y: 0),
        Point(x: 0, y: 108),
        Point(x: 160, y: 108),
        Point(x: 160, y: 0),
      ])
    }
  }

  // MARK: - B3: fewer crossings win over shorter links

  /// `a`, `b` and `c` in the group, with `d` and `e` outside: `a` and `b` both link to
  /// `c`, `a` links out to `d`, `b` to `e`, and `d` to `e`. Arranged, `b` lies on the far
  /// side of the group from `e`. Mirroring would bring `b` nearer `e` and make the lines
  /// shorter in all, but `a`'s line out to `d` would then cross `b`'s line to `c`.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a group is left as it is when mirroring shortens its links but crosses them`(
    flow: ArrangementFlow,
  ) {
    let boxes = [
      Self.group(),
      Self.box(in: 0),
      Self.box(in: 0),
      Self.box(in: 0),
      Self.box(),
      Self.box(),
    ]
    let links = [
      Self.link(5, 2),
      Self.link(5, 4),
      Self.link(2, 3),
      Self.link(1, 3),
      Self.link(1, 4),
    ]

    let frames = Self.frames(boxes, links, flow: flow)

    let target = Self.across(frames[5], flow: flow)
    let linked = abs(Self.across(frames[2], flow: flow) - target)
    let unlinked = abs(Self.across(frames[1], flow: flow) - target)
    #expect(linked > unlinked)
  }
}
