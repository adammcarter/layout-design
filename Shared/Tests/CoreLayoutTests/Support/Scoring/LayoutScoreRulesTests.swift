import Testing

struct LayoutScoreRulesTests {
  private static let today = score()

  private static func score(
    overlaps: Int = 0,
    crampedLabels: Int = 0,
    crossings: Int = 2,
    againstFlow: Int = 1,
    smallestGap: Double = 102,
    area: Double = 1000,
    length: Double = 100,
  ) -> LayoutScore {
    LayoutScore(
      overlaps: overlaps,
      crampedLabels: crampedLabels,
      crossings: crossings,
      againstFlow: againstFlow,
      smallestGap: smallestGap,
      area: area,
      length: length,
    )
  }

  @Test(
    arguments: [
      (score(), []),
      (score(crossings: 0, againstFlow: 0, smallestGap: 40, area: 500, length: 50), []),
      (score(overlaps: 1), [.overlaps]),
      (score(crampedLabels: 1), [.crampedLabels]),
      (score(smallestGap: 39.5), []),
      (score(smallestGap: 39), [.smallestGap]),
      (score(crossings: 3), [.crossings]),
      (score(againstFlow: 2), [.againstFlow]),
      (score(area: 1250), []),
      (score(area: 1250.5), [.area]),
      (score(length: 125), []),
      (score(length: 125.5), [.length]),
      (
        score(
          overlaps: 2,
          crampedLabels: 1,
          crossings: 5,
          againstFlow: 3,
          smallestGap: -4,
          area: 2000,
          length: 300,
        ),
        [.overlaps, .crampedLabels, .smallestGap, .crossings, .againstFlow, .area, .length],
      ),
    ] as [(LayoutScore, [LayoutRule])],
  )
  func `a placement is held to each rule, against today's placement of the same boxes`(
    score: LayoutScore,
    broken: [LayoutRule],
  ) {
    #expect(score.brokenRules(against: Self.today) == broken)
  }
}
