import Testing

struct GroupScoreRulesTests {
  private static func score(
    outside: Int = 0,
    over: Int = 0,
    gap: Double = 40,
    against: Int = 0,
    area: Double = 100,
    overlaps: Int = 0,
  ) -> GroupScore {
    GroupScore(
      outsideGroup: outside,
      overGroups: over,
      smallestGroupGap: gap,
      groupLinksAgainstFlow: against,
      area: area,
      boxes: LayoutScore(
        overlaps: overlaps,
        crampedLabels: 0,
        crossings: 0,
        againstFlow: 0,
        smallestGap: 40,
        area: 100,
        length: 100,
      ),
    )
  }

  private static let cases: [(GroupScore, [GroupRule])] = [
    (score(), []),
    (score(outside: 1), [.outsideGroup]),
    (score(over: 1), [.overGroups]),
    (score(gap: 39), [.groupGap]),
    (score(gap: 39.6), []),
    (score(gap: .infinity), []),
    (score(against: 1), [.groupLinksAgainstFlow]),
    (score(area: 126), [.area]),
    (score(area: 125), []),
    (score(overlaps: 1), [.boxes(.overlaps)]),
    (score(outside: 2, gap: -4, overlaps: 1), [.outsideGroup, .groupGap, .boxes(.overlaps)]),
  ]

  @Test(arguments: cases)
  func `a placement breaks the rules it does worse on than today's, and no others`(
    score: GroupScore,
    rules: [GroupRule],
  ) {
    #expect(score.brokenRules(against: Self.score()) == rules)
  }
}
