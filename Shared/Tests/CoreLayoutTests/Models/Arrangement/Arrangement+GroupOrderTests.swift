import CoreGeometry
import CoreLayout
import Testing

/// Rule D, re-order: in a diagram with a group, after the mirror, each scope in turn (the top
/// level, then each group, the shallowest first) has its boxes split into lines across the
/// flow, and a line takes the order, and inside a group the slide, that makes the straight
/// lines between boxes that hold nothing cross least; kept only when they cross strictly
/// fewer times, and never bringing two boxes of the scope closer than 40. A link with a group
/// at an end is not counted.
struct ArrangementGroupOrderTests {
  private typealias Fixture = GroupFixture

  // MARK: - D2, D3: a group's line takes any order

  /// Four boxes in a chain along the flow, `w`, `x`, `y`, `z`, each a line of its own, link
  /// into a group's four boxes `a`, `b`, `c`, `d`, which sit in one line: `w` to `b`, `x`
  /// to `a`, `y` to `c`, `z` to `d`. The mirror lays the line `d`, `c`, `b`, `a` and one
  /// pair still crosses; an order that is neither the list's nor its reverse (`d`, `c`, `a`,
  /// `b`) clears it, and the chain cannot change order. Red today: one crossing.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a group's line whose links arrive out of order is re-ordered until none cross`(
    flow: ArrangementFlow,
  ) {
    let boxes = [
      Fixture.box(),
      Fixture.box(),
      Fixture.box(),
      Fixture.box(),
      Fixture.group(),
      Fixture.box(in: 4),
      Fixture.box(in: 4),
      Fixture.box(in: 4),
      Fixture.box(in: 4),
    ]
    let links = [
      Fixture.link(0, 1),
      Fixture.link(1, 2),
      Fixture.link(2, 3),
      Fixture.link(0, 6),
      Fixture.link(1, 5),
      Fixture.link(2, 7),
      Fixture.link(3, 8),
    ]

    let arranged = Fixture.arranged(boxes, links, flow: flow)

    #expect(arranged.crossings == 0)
    #expect(arranged.isPlaced)
  }

  // MARK: - D1: the top level is a scope too

  /// Two boxes `x` and `y` side by side before a group, `x` linking to the group's right
  /// box `b` and `y` to its left box `a`; `a` and `b` each lead on to a box of their own
  /// (`c`, `d`), and those to two boxes `z`, `w` side by side after the group, straight.
  /// Mirroring the group or changing its lines only moves the crossing; exchanging `x` and
  /// `y` clears it. Red today: one crossing.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `boxes in no group that link into a group the wrong way round change places`(
    flow: ArrangementFlow,
  ) {
    let boxes = [
      Fixture.box(),
      Fixture.box(),
      Fixture.group(),
      Fixture.box(in: 2),
      Fixture.box(in: 2),
      Fixture.box(in: 2),
      Fixture.box(in: 2),
      Fixture.box(),
      Fixture.box(),
    ]
    let links = [
      Fixture.link(0, 4),
      Fixture.link(1, 3),
      Fixture.link(3, 5),
      Fixture.link(4, 6),
      Fixture.link(5, 7),
      Fixture.link(6, 8),
    ]

    let arranged = Fixture.arranged(boxes, links, flow: flow)

    #expect(arranged.crossings == 0)
    #expect(arranged.across(1, flow: flow) < arranged.across(0, flow: flow))
    #expect(arranged.isPlaced)
  }

  // MARK: - D3: a line of six or more takes its reversal or one exchange of neighbours

  /// Six boxes `p1` to `p6` in one line before a group of two side by side, `a` then `b`:
  /// `p1`, `p2`, `p3` and `p5` link to `a`, `p4` and `p6` to `b`. Exchanging the
  /// neighbours `p4` and `p5` clears the one crossing. Red today.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a line of six boxes exchanges two neighbours when that uncrosses it`(
    flow: ArrangementFlow,
  ) {
    let boxes = Array(repeating: Fixture.box(), count: 6)
      + [Fixture.group(), Fixture.box(in: 6), Fixture.box(in: 6)]
    let links = [
      Fixture.link(0, 7),
      Fixture.link(1, 7),
      Fixture.link(2, 7),
      Fixture.link(4, 7),
      Fixture.link(3, 8),
      Fixture.link(5, 8),
    ]

    let arranged = Fixture.arranged(boxes, links, flow: flow)

    #expect(arranged.crossings == 0)
    #expect(arranged.across(4, flow: flow) < arranged.across(3, flow: flow))
    #expect(arranged.isPlaced)
  }

  // MARK: - D4: inside a group a line slides

  /// A group whose box `a` leads to `b` and to `c`, `c` to `b`: `c` sits alone in the
  /// middle line, to one side of `a` and `b`, in a group as wide as both columns. A box `z`
  /// after the group links from `c` and back to `a`, and that line crosses `c`'s to `b`.
  /// Sliding `c` across into line with `a` and `b` clears it. Red today: one crossing.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a box alone in its line slides across its group to uncross`(flow: ArrangementFlow) {
    let boxes = [
      Fixture.group(),
      Fixture.box(in: 0),
      Fixture.box(in: 0),
      Fixture.box(in: 0),
      Fixture.box(),
    ]
    let links = [
      Fixture.link(3, 2),
      Fixture.link(4, 1),
      Fixture.link(3, 4),
      Fixture.link(1, 2),
      Fixture.link(1, 3),
    ]

    let arranged = Fixture.arranged(boxes, links, flow: flow)

    #expect(arranged.crossings == 0)
    #expect(arranged.isPlaced)
  }

  // MARK: - D5: never closer than 40

  /// A group whose line holds `a` and a deeper, wider `b` (140 by 60), with `c` in the next
  /// line under `a`, 40 past `a` but less than 40 past `b`. Boxes `p` before the group and
  /// `q` after it: `p` links to all three, `a` to `c` and to `q`. Moving `c` into line
  /// with `b` would clear the one crossing, but only by bringing it within 24 of `b` flowing
  /// down, 20 flowing right, so it is refused and the crossing stays. Green today.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a move that would bring two boxes closer than 40 is refused`(flow: ArrangementFlow) {
    let boxes = [
      Fixture.group(),
      Fixture.box(in: 0),
      Fixture.box(in: 0, width: 140, height: 60),
      Fixture.box(in: 0),
      Fixture.box(),
      Fixture.box(),
    ]
    let links = [
      Fixture.link(4, 3),
      Fixture.link(1, 3),
      Fixture.link(4, 2),
      Fixture.link(4, 1),
      Fixture.link(1, 5),
    ]

    let arranged = Fixture.arranged(boxes, links, flow: flow)

    #expect(arranged.score.boxes.smallestGap >= LayoutScore.gapFloor - 0.5)
    #expect(arranged.crossings == 1)
    #expect(arranged.isPlaced)
  }

  // MARK: - D6: strictly fewer crossings, or nothing moves

  /// A group of `a`, `b` and a taller `c` in one line, `p` and `q` before it and `r` beside
  /// it: `p` to `r`, `q` to `r`, `p` to `a`, `q` to `c`. One crossing that no order
  /// clears; exchanging `a` and `b` would only shorten the lines, so nothing moves. Green
  /// today.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a re-order that only shortens the lines is not taken`(flow: ArrangementFlow) {
    let boxes = [
      Fixture.group(),
      Fixture.box(in: 0),
      Fixture.box(in: 0),
      Fixture.box(in: 0, height: 100),
      Fixture.box(),
      Fixture.box(),
      Fixture.box(),
    ]
    let links = [
      Fixture.link(4, 6),
      Fixture.link(5, 6),
      Fixture.link(4, 1),
      Fixture.link(5, 3),
    ]

    let arranged = Fixture.arranged(boxes, links, flow: flow)

    #expect(arranged.across(1, flow: flow) < arranged.across(2, flow: flow))
    #expect(arranged.crossings == 1)
  }

  // MARK: - A link with a group at an end is not counted

  /// A group holding `a`, `b`, `c` with `b` to `a`, `b` to `c` and `c` to `a`, so `c`
  /// sits to one side of the other two; a box `p` after the group links back to `c`, and the
  /// group itself links to `p`. Nothing crosses between boxes. The group's own line to `p`
  /// would cross `c`'s line to `a`, and counting it would slide `c` into line with the
  /// others; it is not counted, so `c` stays to the side. Green today.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a link onto a group does not move what is inside it`(flow: ArrangementFlow) {
    let boxes = [
      Fixture.group(),
      Fixture.box(in: 0),
      Fixture.box(in: 0),
      Fixture.box(in: 0),
      Fixture.box(),
    ]
    let links = [
      Fixture.link(0, 4),
      Fixture.link(2, 3),
      Fixture.link(3, 1),
      Fixture.link(4, 3),
      Fixture.link(2, 1),
    ]

    let arranged = Fixture.arranged(boxes, links, flow: flow)

    #expect(arranged.across(3, flow: flow) < arranged.across(1, flow: flow) - 0.5)
    #expect(arranged.crossings == 0)
  }

  // MARK: - D3: a line of five or fewer tries every order

  /// A group holding `a`, `b`, `c`, `d`, a box `p` before it and a box `q` after it: `a`
  /// to `q`, to `d` and to `p`, `q` to `b`, `p` to `d` and to `q`. The mirror lays the
  /// group's first line `c`, `b`, `a`, with `d` under `a`, and `a`'s line to `q` crosses
  /// `p`'s to `d` by some 30 either way. Neither exchange of neighbours nor the reversal
  /// clears it; the rotation `b`, `a`, `c` does. Green today; the crossing stays if a line
  /// of three tries only its reversal and its exchanges of neighbours.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a line of three takes a rotation that no exchange of neighbours reaches`(
    flow: ArrangementFlow,
  ) {
    let boxes = [
      Fixture.group(),
      Fixture.box(),
      Fixture.box(),
      Fixture.box(in: 0),
      Fixture.box(in: 0),
      Fixture.box(in: 0),
      Fixture.box(in: 0),
    ]
    let links = [
      Fixture.link(3, 2),
      Fixture.link(2, 4),
      Fixture.link(3, 6),
      Fixture.link(3, 1),
      Fixture.link(1, 6),
      Fixture.link(1, 2),
    ]

    let arranged = Fixture.arranged(boxes, links, flow: flow)

    #expect(arranged.crossings == 0)
    #expect(arranged.across(4, flow: flow) < arranged.across(3, flow: flow))
    #expect(arranged.across(3, flow: flow) < arranged.across(5, flow: flow))
    #expect(arranged.isPlaced)
  }

  // MARK: - The scopes are swept again until nothing moves

  /// A group holding `a`, `b`, `c`, `d`, and two boxes `p`, `q` after it: `p` to `d`,
  /// `b` to `d`, `q` to `b`, `a` to `b` and to `q`, `c` to `p`. The mirror lays `c`
  /// and `a` in the group's first line with `b` and then `d` under `a`, and two lines
  /// cross. In the first sweep only `d`'s line, visited after `b`'s, gains, sliding across
  /// toward `c`; only then does `b` gain by sliding level with `q`, in the second sweep.
  /// Green today; one crossing stays after a single sweep.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a line that gains only once a later line has moved is taken in the next sweep`(
    flow: ArrangementFlow,
  ) {
    let boxes = [
      Fixture.group(),
      Fixture.box(),
      Fixture.box(),
      Fixture.box(in: 0),
      Fixture.box(in: 0),
      Fixture.box(in: 0),
      Fixture.box(in: 0),
    ]
    let links = [
      Fixture.link(1, 6),
      Fixture.link(4, 6),
      Fixture.link(2, 4),
      Fixture.link(3, 4),
      Fixture.link(3, 2),
      Fixture.link(5, 1),
    ]

    let arranged = Fixture.arranged(boxes, links, flow: flow)

    #expect(arranged.crossings == 0)
    #expect(abs(arranged.across(4, flow: flow) - arranged.across(2, flow: flow)) < 0.5)
    #expect(arranged.isPlaced)
  }

  // MARK: - D4: a line is never laid out of its group

  /// A group holding `a`, `b`, a box `c` 140 across the flow and 120 along it, and `d`
  /// 260 across and 80 along, with `p` and `q` outside it: `q` to `p`, `p` to `d`,
  /// `c` to `p`, `a` to `d` and to `q`. The group's first line holds `a`, `b` and
  /// `c`; `d`, under `a` and reaching back along the flow beside `c`, joins that line
  /// though it overlaps `a` across it, so their gap is negative. Laid `a`, `c`, `b`,
  /// `d` the line would start before the group's room, and `d` would lie outside the group
  /// with no crossing left; that is refused and the one crossing stays. Green today; red if
  /// a re-ordered line in a group is not kept within the group's padding.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a line whose boxes overlap across the flow is never re-ordered out of its group`(
    flow: ArrangementFlow,
  ) {
    let boxes = [
      Self.box(flow: flow),
      Self.box(flow: flow),
      Fixture.group(),
      Self.box(in: 2, flow: flow),
      Self.box(in: 2, flow: flow),
      Self.box(in: 2, across: 140, along: 120, flow: flow),
      Self.box(in: 2, across: 260, along: 80, flow: flow),
    ]
    let links = [
      Fixture.link(1, 0),
      Fixture.link(0, 6),
      Fixture.link(5, 0),
      Fixture.link(3, 6),
      Fixture.link(3, 1),
    ]

    let arranged = Fixture.arranged(boxes, links, flow: flow)

    let padding = GroupedSample.padding
    let group = arranged.frames[2]
    for frame in arranged.frames[3 ... 6] {
      #expect(frame.minX >= group.minX + padding.left - 0.5)
      #expect(frame.maxX <= group.maxX - padding.right + 0.5)
      #expect(frame.minY >= group.minY + padding.top - 0.5)
      #expect(frame.maxY <= group.maxY - padding.bottom + 0.5)
    }
    #expect(arranged.crossings == 1)
  }

  // MARK: - A diagram with no group is left as it was

  /// Five boxes in no group: `b` to `c` and back, `b` to `a` and to `d`, `c` to `a`,
  /// `d` to `c`, and `e` linked to nothing, beside `b` in the first line. One crossing
  /// stays that exchanging `b` and `e` would clear, but in a diagram with no group the
  /// re-order does not run, so `b` stays before `e`. Green today; red if the top level of
  /// a diagram with no group is re-ordered.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a diagram with no group is not re-ordered even where that would uncross it`(
    flow: ArrangementFlow,
  ) {
    let boxes = Array(repeating: Fixture.box(), count: 5)
    let links = [
      Fixture.link(1, 2),
      Fixture.link(3, 2),
      Fixture.link(2, 1),
      Fixture.link(1, 0),
      Fixture.link(1, 3),
      Fixture.link(2, 0),
    ]

    let arranged = Fixture.arranged(boxes, links, flow: flow)

    #expect(arranged.crossings == 1)
    #expect(arranged.across(1, flow: flow) < arranged.across(4, flow: flow))
  }

  /// A box `across` wide across the flow and `along` deep along it, whichever way it flows.
  private static func box(
    in container: Int? = nil,
    across: Double = 120,
    along: Double = 44,
    flow: ArrangementFlow,
  ) -> ArrangementBox {
    flow == .down
      ? Fixture.box(in: container, width: across, height: along)
      : Fixture.box(in: container, width: along, height: across)
  }
}
