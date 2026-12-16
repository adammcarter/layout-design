import CoreGeometry
import Testing

struct LayoutSampleTests {
  private static let samples = LayoutSample.tuned + LayoutSample.heldOut

  @Test(arguments: samples, [true, false])
  func `the scorer agrees with the count made beside today's library`(
    sample: LayoutSample,
    flowsDown: Bool,
  ) {
    let score = LayoutScore(
      frames: sample.today(flowsDown: flowsDown),
      links: sample.links,
      flowsDown: flowsDown,
    )

    let frozen = sample.todayScore(flowsDown: flowsDown)
    #expect(score.overlaps == frozen.overlaps)
    #expect(score.crampedLabels == frozen.crampedLabels)
    #expect(score.crossings == frozen.crossings)
    #expect(score.againstFlow == frozen.againstFlow)
    #expect(abs(score.smallestGap - frozen.smallestGap) < 0.5)
    #expect(abs(score.area - frozen.area) < 0.5)
    #expect(abs(score.length - frozen.length) < 0.5)
  }

  @Test(arguments: samples, [true, false])
  func `today's library keeps every box its size and breaks none of the rules it is held up for`(
    sample: LayoutSample,
    flowsDown: Bool,
  ) {
    let frames = sample.today(flowsDown: flowsDown)
    let score = sample.todayScore(flowsDown: flowsDown)

    #expect(frames.map(\.size) == sample.sizes)
    #expect(score.brokenRules(against: score) == [])
  }

  @Test(arguments: samples)
  func `every link of a sample joins two of its boxes`(sample: LayoutSample) {
    let boxes = sample.sizes.indices

    #expect(
      sample.links.allSatisfy { link in
        boxes.contains(link.from) && boxes.contains(link.to)
      },
    )
  }

  @Test
  func `the samples are split into ones to tune on and ones kept unseen`() {
    #expect(LayoutSample.tuned.map(\.isHeldOut) == Array(repeating: false, count: 7))
    #expect(LayoutSample.heldOut.map(\.isHeldOut) == Array(repeating: true, count: 4))
  }
}
