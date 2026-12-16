import CoreGeometry
import CoreLayout
import Testing

/// Rule E, second pass: once a diagram with a group is arranged, each box in a group is
/// pulled across the flow towards the boxes linked to it from outside its group, the diagram
/// is arranged again with each group's boxes in the order of their pulls, and the second
/// arrangement is kept only when its boxes' lines cross strictly fewer times.
struct ArrangementGroupSecondPassTests {
  private typealias Fixture = GroupFixture

  /// A group of three boxes `a`, `b`, `c` in one line, `r` and `s` before it and `p` and
  /// `q` after it: `s` to `a`, `r` to `b`, `q` to `c`, `b` to `p`, `a` to `q`. The first
  /// arrangement, mirror and re-order included, keeps one crossing; laid again with `a` and
  /// `b` in the order of their pulls, none. Red today: one crossing.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a second pass in the order of the pulls is kept when it crosses less`(
    flow: ArrangementFlow,
  ) {
    let boxes = [
      Fixture.group(),
      Fixture.box(in: 0),
      Fixture.box(in: 0),
      Fixture.box(in: 0),
      Fixture.box(),
      Fixture.box(),
      Fixture.box(),
      Fixture.box(),
    ]
    let links = [
      Fixture.link(5, 3),
      Fixture.link(6, 2),
      Fixture.link(7, 1),
      Fixture.link(2, 4),
      Fixture.link(1, 5),
    ]

    let arranged = Fixture.arranged(boxes, links, flow: flow)

    #expect(arranged.crossings == 0)
    #expect(arranged.isPlaced)
  }

  /// A group of `a`, `b` (60 deep) and `c` (60 deep) in a loop, `a` to `b` to `c` and `c`
  /// back to `a`, and a box `p` before the group linking to `a`. The first arrangement puts
  /// `a` first along the flow and nothing crosses. `a`'s pull is `p`'s middle and the other
  /// two keep their own, so the second pass lays them `b`, `a`, `c` and the loop opens
  /// elsewhere, `a` last; nothing crosses there either, which is not fewer, so the first
  /// stands. Green today.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a second pass that crosses as often is not taken`(flow: ArrangementFlow) {
    let boxes = [
      Fixture.group(),
      Fixture.box(in: 0),
      Fixture.box(in: 0, height: 60),
      Fixture.box(in: 0, height: 60),
      Fixture.box(),
    ]
    let links = [
      Fixture.link(2, 3),
      Fixture.link(1, 2),
      Fixture.link(4, 1),
      Fixture.link(3, 1),
    ]

    let arranged = Fixture.arranged(boxes, links, flow: flow)

    #expect(arranged.along(1, flow: flow) < arranged.along(2, flow: flow))
    #expect(arranged.along(2, flow: flow) < arranged.along(3, flow: flow))
    #expect(arranged.crossings == 0)
  }

  /// A group of `a`, a taller `b` (100 deep), `c` and `d`, with `p`, `q` and `r` outside:
  /// `b` to `q`, `c` to `d`, `r` to `d`, `b` to `c`, `q` to `d`, `d` back to `b`. The
  /// first arrangement, re-order included, crosses nowhere; the second pass would cross
  /// once, so it is not taken. Red today, for rule D: three crossings.
  @Test(arguments: [ArrangementFlow.down, .right])
  func `a second pass that crosses more is not taken`(flow: ArrangementFlow) {
    let boxes = [
      Fixture.group(),
      Fixture.box(in: 0),
      Fixture.box(in: 0, height: 100),
      Fixture.box(in: 0),
      Fixture.box(in: 0),
      Fixture.box(),
      Fixture.box(),
      Fixture.box(),
    ]
    let links = [
      Fixture.link(2, 6),
      Fixture.link(3, 4),
      Fixture.link(7, 4),
      Fixture.link(2, 3),
      Fixture.link(6, 4),
      Fixture.link(4, 2),
    ]

    let arranged = Fixture.arranged(boxes, links, flow: flow)

    #expect(arranged.crossings == 0)
    #expect(arranged.isPlaced)
  }
}
