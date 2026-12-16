import CoreGeometry
import CoreLayout
import Testing

/// When the level outside a group is put in order across the flow, a link that ends inside a
/// group pulls from where the box it ends at sits in the group, not from the group's middle.
struct ArrangementGroupPullTests {
  private typealias Fixture = GroupFixture

  /// Three groups and two boxes in no group: group `a` holds `a1` and `a2`, group `b`
  /// holds `b1`, group `c` holds `c1`; `a1` links to `c1` and to `p`, `b1` to `c1`,
  /// `c1` to `p`, and `a2` to `q`. Ordered from the groups' middles one pair of lines
  /// crosses, and no later rule clears it; ordered from where `a1` and `a2` sit in their
  /// group, none does. Cut down from a generated diagram (seed 48). Red with the pull taken
  /// from the groups' middles: one crossing in each flow.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `boxes outside a group are ordered by where the boxes inside it that they link to sit`(
    flow: ArrangementFlow,
  ) {
    let boxes = [
      Fixture.group(),
      Fixture.group(),
      Fixture.group(),
      Fixture.box(in: 0),
      Fixture.box(in: 1),
      Fixture.box(in: 2),
      Fixture.box(),
      Fixture.box(),
      Fixture.box(in: 0),
    ]
    let links = [
      Fixture.link(3, 5),
      Fixture.link(4, 5),
      Fixture.link(3, 6),
      Fixture.link(5, 6),
      Fixture.link(8, 7),
    ]

    let arranged = Fixture.arranged(boxes, links, flow: flow)

    #expect(arranged.crossings == 0)
    #expect(arranged.isPlaced)
  }

  /// Three groups and four boxes in no group: group `a` holds `a1`, group `b` holds `b1`,
  /// group `c` holds `c1` and `c2`; `a1` links to `p`, `b1` to `q`, `q` to `c1`, `r`
  /// to `p` and to `c2`. Ordered from the groups' middles one pair of lines crosses; ordered
  /// from where `c1` and `c2` sit in their group, none does. Cut down from a generated
  /// diagram (seed 29). Red with the pull taken from the groups' middles: one crossing in
  /// each flow; red flowing right with the pull taken from the wrong side of the group.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a box outside groups is ordered by where in a group the box it links to sits`(
    flow: ArrangementFlow,
  ) {
    let boxes = [
      Fixture.group(),
      Fixture.group(),
      Fixture.group(),
      Fixture.box(in: 0),
      Fixture.box(in: 1),
      Fixture.box(),
      Fixture.box(),
      Fixture.box(in: 2),
      Fixture.box(),
      Fixture.box(in: 2),
    ]
    let links = [
      Fixture.link(3, 5),
      Fixture.link(4, 6),
      Fixture.link(6, 7),
      Fixture.link(8, 5),
      Fixture.link(8, 9),
    ]

    let arranged = Fixture.arranged(boxes, links, flow: flow)

    #expect(arranged.crossings == 0, "\(flow)")
    #expect(arranged.isPlaced)
  }

  /// A group `a` holding a group `b`, which holds `b1` and `b2`, and `a` holding `a1` too,
  /// with four boxes in no group: `b2` links to `p`, `p` to `a1`, `b1` to `q`, `q` to
  /// `r` and to `s`, `a1` to `r`. Ordered from the groups' middles one pair of lines
  /// crosses; ordered from where `b1` and `b2` sit, two levels down, none does. Cut down from
  /// a generated diagram (seed 45). Red with the pull taken from the groups' middles: one
  /// crossing in each flow.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a box outside groups is ordered by where a box two groups down sits`(
    flow: ArrangementFlow,
  ) {
    let boxes = [
      Fixture.group(),
      Fixture.group(in: 0),
      Fixture.box(in: 1),
      Fixture.box(in: 1),
      Fixture.box(),
      Fixture.box(in: 0),
      Fixture.box(),
      Fixture.box(),
      Fixture.box(),
    ]
    let links = [
      Fixture.link(3, 4),
      Fixture.link(4, 5),
      Fixture.link(2, 6),
      Fixture.link(6, 7),
      Fixture.link(5, 7),
      Fixture.link(6, 8),
    ]

    let arranged = Fixture.arranged(boxes, links, flow: flow)

    #expect(arranged.crossings == 0, "\(flow)")
    #expect(arranged.isPlaced)
  }

  /// Two groups each holding a group, `a` round `a'` and `b` round `b'`, a third group `c`
  /// and boxes in no group; links from `a'`'s box and `b'`'s box, two groups down, run to
  /// boxes in `a`, `c` and outside. Where those two boxes sit is found by adding up each
  /// group's place on the way out; taken from where they sit in their own group alone, one pair
  /// of lines crosses in each flow. Cut down from a generated diagram (seed 1).
  @Test(arguments: [ArrangementFlow.down, .right])
  func `where a box two groups down sits counts every group on the way out`(
    flow: ArrangementFlow,
  ) {
    let boxes = [
      Fixture.group(),
      Fixture.group(in: 0),
      Fixture.group(),
      Fixture.group(in: 2),
      Fixture.group(),
      Fixture.box(in: 0),
      Fixture.box(in: 1),
      Fixture.box(in: 3),
      Fixture.box(in: 4),
      Fixture.box(),
      Fixture.box(in: 4),
      Fixture.box(),
    ]
    let links = [
      Fixture.link(5, 7),
      Fixture.link(8, 6),
      Fixture.link(7, 8),
      Fixture.link(5, 9),
      Fixture.link(10, 6),
      Fixture.link(5, 11),
      Fixture.link(10, 11),
    ]

    let arranged = Fixture.arranged(boxes, links, flow: flow)

    #expect(arranged.crossings == 0, "\(flow)")
    #expect(arranged.isPlaced)
  }

  /// Five groups, two of them inside a third, and a box in no group, linked so that the pull from
  /// where the boxes sit inside their groups points one way: taken from the wrong side of each
  /// group, one pair of lines crosses in each flow. Cut down from a generated diagram (seed 16).
  @Test(arguments: [ArrangementFlow.down, .right])
  func `the pull is taken from the side of the group the box inside it sits on`(
    flow: ArrangementFlow,
  ) {
    let boxes = [
      Fixture.group(),
      Fixture.group(),
      Fixture.group(),
      Fixture.group(in: 1),
      Fixture.group(in: 1),
      Fixture.box(in: 0),
      Fixture.box(in: 1),
      Fixture.box(in: 2),
      Fixture.box(in: 3),
      Fixture.box(in: 4),
      Fixture.box(in: 1),
      Fixture.box(in: 3),
      Fixture.box(),
      Fixture.box(in: 2),
    ]
    let links = [
      Fixture.link(5, 6),
      Fixture.link(5, 7),
      Fixture.link(7, 9),
      Fixture.link(6, 10),
      Fixture.link(8, 12),
      Fixture.link(11, 13),
      Fixture.link(10, 13),
    ]

    let arranged = Fixture.arranged(boxes, links, flow: flow)

    #expect(arranged.crossings == 0, "\(flow)")
    #expect(arranged.isPlaced)
  }

  /// Four groups whose links run round a loop, `a` to `c` to `d` and back to `a`, so that one
  /// is drawn against the flow and its ends change places; the pull from where the boxes sit
  /// inside the groups must change places with them. Kept unturned, one pair of lines crosses in
  /// each flow. Cut down from a generated diagram (seed 24).
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a link drawn against the flow pulls from the boxes it really joins`(
    flow: ArrangementFlow,
  ) {
    let boxes = [
      Fixture.group(),
      Fixture.group(in: 0),
      Fixture.group(),
      Fixture.group(),
      Fixture.box(in: 0),
      Fixture.box(in: 2),
      Fixture.box(in: 3),
      Fixture.box(in: 1),
      Fixture.box(),
      Fixture.box(in: 0),
      Fixture.box(in: 2),
      Fixture.box(in: 1),
      Fixture.box(in: 1),
    ]
    let links = [
      Fixture.link(4, 5),
      Fixture.link(5, 6),
      Fixture.link(5, 8),
      Fixture.link(4, 9),
      Fixture.link(7, 10),
      Fixture.link(6, 11),
      Fixture.link(5, 12),
    ]

    let arranged = Fixture.arranged(boxes, links, flow: flow)

    #expect(arranged.crossings == 0, "\(flow)")
    #expect(arranged.isPlaced)
  }
}
