import CoreGeometry
import CoreLayout
import Testing

/// The routing against the samples, between their boxes as the layout arranges them and as
/// today's library places them. The rule was written down before any route was drawn; the
/// numbers it is held to are where arrows stood before they were routed as a set.
struct RoutingSamplesTests {
  private static let samples = LayoutSample.tuned + LayoutSample.heldOut

  @Test(arguments: LayoutSample.tuned, [true, false])
  func `a sample has no route through a box or along another, and no label over a label or box`(
    sample: LayoutSample,
    isArranged: Bool,
  ) {
    for score in sample.routeScores(isArranged: isArranged) {
      #expect(score.throughBoxes == 0)
      #expect(score.sharedStretches == 0)
      #expect(score.labelsOverLabels == 0)
      #expect(score.labelsOverBoxes == 0)
    }
  }

  @Test(arguments: LayoutSample.heldOut, [true, false])
  func `a sample that was held out passes as arranged; two miss on today's frames, flowing right`(
    sample: LayoutSample,
    isArranged: Bool,
  ) {
    for (flowsDown, score) in zip([true, false], sample.routeScores(isArranged: isArranged)) {
      let isOnTodaysFlowingRight = !isArranged && !flowsDown
      let sharedLines = sample.name == "big30" && isOnTodaysFlowingRight ? 5 : 0
      let labelsOverBoxes = sample.name == "hub" && isOnTodaysFlowingRight ? 1 : 0

      #expect(score.throughBoxes == 0)
      #expect(score.sharedStretches == sharedLines)
      #expect(score.labelsOverLabels == 0)
      #expect(score.labelsOverBoxes == labelsOverBoxes)
    }
  }

  @Test(arguments: [(true, 76, 45, 74265.0), (false, 91, 60, 78886.0)])
  func `over the samples, labels over lines, crossings and length stay within the rule`(
    isArranged: Bool,
    labelsOverLines: Int,
    crossings: Int,
    length: Double,
  ) {
    let total = Self.total(isArranged: isArranged)

    #expect(total.labelsOverLines <= labelsOverLines)
    #expect(total.crossings <= crossings)
    #expect(total.length <= length * 1.25)
  }

  @Test(arguments: [(true, [0, 0, 0, 0, 14, 38, 320]), (false, [0, 5, 0, 1, 10, 36, 270])])
  func `over the samples, the counts stand as recorded`(
    isArranged: Bool,
    counts: [Int],
  ) {
    let total = Self.total(isArranged: isArranged)

    #expect(
      [
        total.throughBoxes,
        total.sharedStretches,
        total.labelsOverLabels,
        total.labelsOverBoxes,
        total.labelsOverLines,
        total.crossings,
        total.bends,
      ] == counts,
    )
  }

  private static func total(isArranged: Bool) -> RouteScore {
    RouteScore.total(
      of: samples.flatMap { sample in
        sample.routeScores(isArranged: isArranged)
      },
    )
  }
}
