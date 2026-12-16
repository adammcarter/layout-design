/// The label of a link, as the gap after the rank its link starts in sees it: where it
/// sits across the flow and the room it takes.
struct RankLabel {
  /// The rank the label's link starts in; the label gets its room in the gap after it.
  let rank: Int

  /// Where the label's middle sits across the flow: half way between the two ends of its
  /// link's first stretch.
  let middle: Double

  /// The room the label takes across the flow.
  let breadth: Double

  /// The room the label takes along the flow.
  let depth: Double

  /// The gap after each rank: the plain gap, or what the labels there need. Labels that
  /// would sit side by side closer than they are broad go in rows, one behind the other
  /// along the flow, and the gap holds every row with clear room at each end.
  static func gaps(
    for labels: [RankLabel],
    rankCount: Int,
  ) -> [Double] {
    (0 ..< rankCount).map { rank in
      let here = labels
        .filter { $0.rank == rank }
        .sorted { first, second in
          first.middle - first.breadth / 2 < second.middle - second.breadth / 2
        }

      var rows: [(end: Double, depth: Double)] = []
      for label in here {
        let start = label.middle - label.breadth / 2
        let free = rows.firstIndex { row in
          row.end + ArrangementMetrics.labelRowSlack <= start
        }
        if let free {
          rows[free] = (end: start + label.breadth, depth: max(rows[free].depth, label.depth))
        } else {
          rows.append((end: start + label.breadth, depth: label.depth))
        }
      }
      guard !rows.isEmpty else {
        return ArrangementMetrics.rankGap
      }

      let depth = rows.reduce(0) { sum, row in
        sum + row.depth
      }
      return max(
        ArrangementMetrics.rankGap,
        depth + Double(rows.count - 1) * ArrangementMetrics.labelRowGap
          + 2 * ArrangementMetrics.labelClearance,
      )
    }
  }
}
