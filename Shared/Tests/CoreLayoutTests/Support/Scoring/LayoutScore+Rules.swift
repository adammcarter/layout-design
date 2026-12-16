extension LayoutScore {
  /// The closest two boxes may sit, whatever today's library does: the spacing it uses.
  static let gapFloor = 40.0

  /// How many times today's area, and today's link length, a placement may reach.
  static let sizeLimit = 1.25

  /// The give on the gap floor, in points: less than anyone can see.
  private static let give = 0.5

  /// The rules this placement breaks, judged against today's placement of the same boxes.
  /// None means it is at least as good.
  func brokenRules(against today: LayoutScore) -> [LayoutRule] {
    let rules: [(LayoutRule, Bool)] = [
      (.overlaps, overlaps > 0),
      (.crampedLabels, crampedLabels > 0),
      (.smallestGap, smallestGap < Self.gapFloor - Self.give),
      (.crossings, crossings > today.crossings),
      (.againstFlow, againstFlow > today.againstFlow),
      (.area, area > today.area * Self.sizeLimit),
      (.length, length > today.length * Self.sizeLimit),
    ]

    return rules.filter(\.1).map(\.0)
  }
}
