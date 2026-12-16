extension GroupScore {
  /// The give on the gap floor, in points: less than anyone can see.
  private static let give = 0.5

  /// The rules this placement breaks, judged against today's placement of the same boxes
  /// and groups. None means it is at least as good. A group keeps the same floor from what
  /// is outside it as two boxes keep from each other, and the area the same limit.
  func brokenRules(against today: GroupScore) -> [GroupRule] {
    let rules: [(GroupRule, Bool)] = [
      (.outsideGroup, outsideGroup > 0),
      (.overGroups, overGroups > 0),
      (.groupGap, smallestGroupGap < LayoutScore.gapFloor - Self.give),
      (.groupLinksAgainstFlow, groupLinksAgainstFlow > today.groupLinksAgainstFlow),
      (.area, area > today.area * LayoutScore.sizeLimit),
    ]

    return rules.filter(\.1).map(\.0) + boxes.brokenRules(against: today.boxes).map { rule in
      GroupRule.boxes(rule)
    }
  }
}
