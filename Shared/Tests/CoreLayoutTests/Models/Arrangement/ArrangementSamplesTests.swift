import CoreGeometry
import CoreLayout
import Testing

/// The layout against the samples: the seven it was tuned on, and the four that were held
/// out until it was frozen and are regression samples since.
struct ArrangementSamplesTests {
  private static let samples = LayoutSample.tuned + LayoutSample.heldOut

  @Test(arguments: samples, [true, false])
  func `every box of a sample keeps its size and its place in the list`(
    sample: LayoutSample,
    flowsDown: Bool,
  ) {
    let frames = sample.arranged(flowsDown: flowsDown)

    #expect(frames.map(\.size) == sample.sizes)
  }

  @Test(arguments: samples, [true, false])
  func `a sample is arranged from the origin`(
    sample: LayoutSample,
    flowsDown: Bool,
  ) {
    let frames = sample.arranged(flowsDown: flowsDown)

    #expect(frames.map(\.minX).min() == 0)
    #expect(frames.map(\.minY).min() == 0)
  }

  @Test(arguments: LayoutSample.tuned, [true, false])
  func `a sample is arranged at least as well as today's library arranges it`(
    sample: LayoutSample,
    flowsDown: Bool,
  ) {
    let frames = sample.arranged(flowsDown: flowsDown)

    let score = LayoutScore(frames: frames, links: sample.links, flowsDown: flowsDown)
    let today = sample.todayScore(flowsDown: flowsDown)
    #expect(score.brokenRules(against: today) == [], "\(score) against \(today)")
  }

  @Test(arguments: LayoutSample.heldOut, [true, false])
  func `a sample that was held out is arranged as well as today's, but for one crossing in mesh`(
    sample: LayoutSample,
    flowsDown: Bool,
  ) {
    let frames = sample.arranged(flowsDown: flowsDown)

    let score = LayoutScore(frames: frames, links: sample.links, flowsDown: flowsDown)
    let today = sample.todayScore(flowsDown: flowsDown)
    let known: [LayoutRule] = sample.name == "mesh" ? [.crossings] : []
    #expect(score.brokenRules(against: today) == known, "\(score) against \(today)")
    #expect(score.crossings <= today.crossings + 1)
  }

  @Test(arguments: [LayoutSample.tuned, LayoutSample.heldOut])
  func `over a set of samples, no more links point through a box than in today's arrangements`(
    samples: [LayoutSample],
  ) {
    var arranged = 0
    var today = 0
    for sample in samples {
      for flowsDown in [true, false] {
        arranged += LinkLines.throughBoxes(
          frames: sample.arranged(flowsDown: flowsDown),
          links: sample.links,
        )
        today += LinkLines.throughBoxes(
          frames: sample.today(flowsDown: flowsDown),
          links: sample.links,
        )
      }
    }

    #expect(arranged <= today, "\(arranged) against \(today)")
  }
}
