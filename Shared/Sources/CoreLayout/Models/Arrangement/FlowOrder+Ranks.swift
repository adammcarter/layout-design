extension FlowOrder {
  /// The rank of each box along the flow, the first rank being zero. Every step goes to a
  /// later rank. A box sits in the earliest rank its steps allow, but for a box more steps
  /// leave than arrive at, which sits in the latest, so the steps are short.
  func ranks(along steps: [(from: Int, to: Int)]) -> [Int] {
    var before = Array(repeating: [Int](), count: boxes.count)
    var after = before
    for step in steps {
      after[step.from].append(step.to)
      before[step.to].append(step.from)
    }

    var ranks = Array(repeating: 0, count: boxes.count)
    for box in boxes {
      ranks[box] = (before[box].map { ranks[$0] }.max() ?? -1) + 1
    }
    for box in boxes.reversed() where after[box].count > before[box].count {
      ranks[box] = (after[box].map { ranks[$0] }.min() ?? ranks[box] + 1) - 1
    }

    let first = ranks.min() ?? 0
    return ranks.map { $0 - first }
  }
}
