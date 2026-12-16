import CoreGeometry
import CoreLayout
import Testing

/// The routing against the grouped samples, between their boxes and groups as today's
/// library places them. The counts are where arrows stand now that a link goes round a
/// group it has no end in. Before that rule, with every group open to every link, they
/// stood at 2 and 10 routes through such a group and at `[0, 0, 0, 0, 3, 0, 38]` and
/// `[0, 0, 0, 0, 3, 26, 80]`: those are the numbers the arrows on arranged groups are
/// held to.
struct RoutingGroupedSamplesTests {
  @Test(arguments: [(false, 0), (true, 1)])
  func `on today's frames, routes through a group they have no end in stand as recorded`(
    isHeldOut: Bool,
    count: Int,
  ) {
    let samples = Self.samples(isHeldOut: isHeldOut)
    var total = 0
    for sample in samples {
      for flowsDown in [true, false] {
        total += sample.routesThroughOtherGroups(between: sample.today(flowsDown: flowsDown))
      }
    }

    #expect(total == count)
  }

  @Test(arguments: [
    (false, [0, 0, 0, 0, 2, 0, 39]),
    (true, [0, 0, 0, 0, 3, 29, 87]),
  ])
  func `on today's frames, the counts of the routes stand as recorded`(
    isHeldOut: Bool,
    counts: [Int],
  ) {
    let total = RouteScore.total(
      of: Self.samples(isHeldOut: isHeldOut).flatMap { sample in
        [true, false].map { flowsDown in
          sample.routeScore(between: sample.today(flowsDown: flowsDown))
        }
      },
    )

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

  /// The samples as the layout arranges them. The bar, set before groups were laid out:
  /// nothing of the arrows' own four, no route through a group it has no end in, and labels
  /// over another route's line and crossings at most 3 and 0 tuned, 3 and 26 held out. The
  /// arrows stand over it: tuned by two crossings (nested flowing right, crossGroup flowing
  /// down); the first held-out four by six crossings, 31 of the 32 in bigGrouped. At the
  /// verdict, at `275821c`, those four stood at 4 labels and 54 crossings; the re-order
  /// and the second pass of the layout brought them here (32 crossings, 104 bends). Taking
  /// the order outside a group from where the box inside it sits adds one crossing on
  /// bigGrouped flowing down (17 to 18), 33 in all with 107 bends; it is kept for what it
  /// wins: dataPipeline flowing down 5 to 1 crossings between boxes, the second pair 39 to 30
  /// labels over another route's line. Recorded, not passed; the bar does not move.
  @Test(
    arguments: [
      (false, [0, 0, 0, 0, 2, 2, 49]),
      (true, [0, 0, 0, 0, 3, 33, 107]),
    ],
  )
  func `as arranged, the samples' routes stand as recorded, over the bar for crossings`(
    isHeldOut: Bool,
    counts: [Int],
  ) {
    var through = 0
    var scores: [RouteScore] = []
    for sample in Self.samples(isHeldOut: isHeldOut) {
      for flowsDown in [true, false] {
        let frames = sample.arranged(flowsDown: flowsDown)
        through += sample.routesThroughOtherGroups(between: frames)
        scores.append(sample.routeScore(between: frames))
      }
    }
    let total = RouteScore.total(of: scores)

    #expect(through == 0)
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

  /// The second held-out pair as the layout arranges it, judged once at `cebed33`. On
  /// today's frames the same router gives the pair 11 labels over another route's line and
  /// 31 crossings, and no route through a group it has no end in; as arranged it stood at
  /// 39 and 46 (129 bends), with one such route (orderingSystem flowing right). With the order
  /// outside a group taken from where the boxes inside it sit it stands at 30 and 44 (152
  /// bends), a tuned number, the route through a group unchanged. Recorded, not passed.
  @Test
  func `as arranged, the second held-out pair's routes stand as they were judged`() {
    var through = 0
    var scores: [RouteScore] = []
    for sample in GroupedSample.heldOutSecond {
      for flowsDown in [true, false] {
        let frames = sample.arranged(flowsDown: flowsDown)
        through += sample.routesThroughOtherGroups(between: frames)
        scores.append(sample.routeScore(between: frames))
      }
    }
    let total = RouteScore.total(of: scores)

    #expect(through == 1)
    #expect(
      [
        total.throughBoxes,
        total.sharedStretches,
        total.labelsOverLabels,
        total.labelsOverBoxes,
        total.labelsOverLines,
        total.crossings,
        total.bends,
      ] == [0, 0, 0, 0, 30, 44, 152],
    )
  }

  /// The tuned samples, or the first held-out ones. Picked inside the test, so that a failure
  /// prints only whether they are held out, never a sample.
  private static func samples(isHeldOut: Bool) -> [GroupedSample] {
    isHeldOut ? GroupedSample.heldOut : GroupedSample.tuned
  }
}
