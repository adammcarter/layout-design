import CoreGeometry
import Testing

struct GroupedSampleTests {
  private static let samples = GroupedSample.tuned + GroupedSample.heldOut
    + GroupedSample.heldOutSecond

  @Test
  func `five samples may be tuned on and four are held out`() {
    #expect(GroupedSample.tuned.map(\.isHeldOut) == Array(repeating: false, count: 5))
    #expect(GroupedSample.heldOut.map(\.isHeldOut) == Array(repeating: true, count: 4))
  }

  @Test
  func `two more samples are held out for the second verdict`() {
    #expect(GroupedSample.heldOutSecond.map(\.isHeldOut) == [true, true])
  }

  @Test(arguments: samples)
  func `every list of a sample has a place for each box`(sample: GroupedSample) {
    #expect(sample.containers.count == sample.sizes.count)
    #expect(sample.todayDown.count == sample.sizes.count)
    #expect(sample.todayRight.count == sample.sizes.count)
  }

  @Test(arguments: samples)
  func `a group that holds boxes has no size of its own, and every other box has one`(
    sample: GroupedSample,
  ) {
    let isGroup = GroupTree.isGroup(holders: GroupTree.holders(of: sample.containers))

    #expect(sample.sizes.map { $0 == .zero } == isGroup)
  }

  @Test(arguments: samples)
  func `every container names a group of the sample, and none comes round in a loop`(
    sample: GroupedSample,
  ) {
    let holders = GroupTree.holders(of: sample.containers)

    #expect(holders.map(\.first) == sample.containers)
    #expect(holders.allSatisfy { $0.count < sample.sizes.count })
  }

  @Test(arguments: samples)
  func `no link joins a box to itself or to a group that holds it`(sample: GroupedSample) {
    let holders = GroupTree.holders(of: sample.containers)

    for link in sample.links {
      #expect(link.from != link.to)
      #expect(!holders[link.from].contains(link.to))
      #expect(!holders[link.to].contains(link.from))
    }
  }

  @Test(arguments: samples, [true, false])
  func `today's placement of a sample breaks none of the rules`(
    sample: GroupedSample,
    flowsDown: Bool,
  ) {
    let score = sample.score(of: sample.today(flowsDown: flowsDown), flowsDown: flowsDown)

    #expect(score.brokenRules(against: score) == [], "\(score)")
  }
}
