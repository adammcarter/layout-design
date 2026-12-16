/// Works out where each node of a part's ranks sits across the flow.
///
/// Every stretch of a link pulls its two ends into line, and each rank in turn is settled
/// where its pulls are least strained with its nodes kept in order and no closer than their
/// gaps. Settling the ranks over and over brings the whole part to rest, or stops when the
/// passes run out: a part of some 25 boxes or more is then still short of rest. Wherever it
/// stops, every rank is in order and no closer than its gaps.
struct RankSpreader {
  /// Where each node's line is across the flow: its middle, unless the node was given a
  /// line off its middle.
  private(set) var middles: [Double]

  private let ranks: [[Int]]

  /// For each rank, the least each node's line may be from the start of the rank's first.
  private let offsets: [[Double]]
  private let pulls: [[(node: Int, strength: Double)]]

  /// The widths are the boxes', across the flow; a point a link passes through has none.
  /// The lines are how far from its middle each box is lined up with what it is linked to:
  /// nothing for a plain box, so that its middle is.
  init(
    layers: RankLayers,
    widths: [Double],
    lines: [Double],
  ) {
    let boxCount = layers.boxCount
    var pulls = Array(repeating: [(node: Int, strength: Double)](), count: layers.nodeCount)
    for stretch in layers.stretches.joined() {
      let passing = [stretch.upper, stretch.lower].count { $0 >= boxCount }
      let strength = [
        ArrangementMetrics.boxPull,
        ArrangementMetrics.passingPull,
        ArrangementMetrics.straightPull,
      ][passing]
      pulls[stretch.upper].append((node: stretch.lower, strength: strength))
      pulls[stretch.lower].append((node: stretch.upper, strength: strength))
    }

    let passingCount = layers.nodeCount - boxCount
    let before = zip(widths, lines).map { $0 / 2 + $1 } + Array(repeating: 0, count: passingCount)
    let after = zip(widths, lines).map { $0 / 2 - $1 } + Array(repeating: 0, count: passingCount)
    ranks = layers.ranks
    offsets = layers.ranks.map { rank in
      var offsets = [before[rank.first ?? 0]]
      for (first, second) in zip(rank, rank.dropFirst()) {
        let passing = [first, second].count { $0 >= boxCount }
        let gap = [
          ArrangementMetrics.boxGap,
          ArrangementMetrics.linkGap,
          ArrangementMetrics.laneGap,
        ][passing]
        offsets.append((offsets.last ?? 0) + after[first] + before[second] + gap)
      }
      return offsets
    }
    self.pulls = pulls
    middles = Array(repeating: 0, count: layers.nodeCount)
    for (rank, offsets) in zip(ranks, offsets) {
      for (node, offset) in zip(rank, offsets) {
        middles[node] = offset
      }
    }
  }

  /// Brings the part to rest twice. First with every pull growing with its length, which
  /// balances the part. Then with every pull as strong however long it is, which brings the
  /// stretches that can be straight fully into line and leaves the balance where nothing
  /// pulls harder one way than the other.
  mutating func spread() {
    settleEveryRank(isStraightening: false)
    settleEveryRank(isStraightening: true)
  }

  /// Settles every rank along the flow and back, until nothing moves or the passes run out.
  private mutating func settleEveryRank(isStraightening: Bool) {
    let alongAndBack = Array(ranks.indices) + ranks.indices.reversed()
    for _ in 0 ..< ArrangementMetrics.spreadingPasses {
      var moved = 0.0
      for rank in alongAndBack {
        moved = max(moved, settle(rank, isStraightening: isStraightening))
      }

      if moved < ArrangementMetrics.settledMovement {
        break
      }
    }
  }

  /// Moves a rank's nodes to where their pulls are least strained; returns how far the one
  /// that moved furthest went.
  private mutating func settle(
    _ rank: Int,
    isStraightening: Bool,
  ) -> Double {
    let wanted = ranks[rank].map { node in
      wantedMiddle(of: node, isStraightening: isStraightening)
    }
    let settled = Self.settled(wanted, offsets: offsets[rank])

    var moved = 0.0
    for (node, middle) in zip(ranks[rank], settled) {
      moved = max(moved, abs(middle - middles[node]))
      middles[node] = middle
    }

    return moved
  }

  /// Where a node's pulls would have it, and how hard they pull in all. While straightening,
  /// a pull is weakened by its length, so that it is as strong however long it is.
  private func wantedMiddle(
    of node: Int,
    isStraightening: Bool,
  ) -> (middle: Double, strength: Double) {
    var sum = 0.0
    var strength = 0.0
    for pull in pulls[node] {
      let length = max(abs(middles[pull.node] - middles[node]), ArrangementMetrics.straightReach)
      let pullStrength = isStraightening ? pull.strength / length : pull.strength
      sum += middles[pull.node] * pullStrength
      strength += pullStrength
    }

    return strength > 0
      ? (middle: sum / strength, strength: strength)
      : (middle: middles[node], strength: ArrangementMetrics.restingPull)
  }

  /// The middles nearest to the wanted ones, each weighed by its strength, that keep their
  /// order and stay at least as far apart as their offsets are. Neighbours that want to pass
  /// each other are joined into a run that moves as one, to the middle of what its nodes want.
  private static func settled(
    _ wanted: [(middle: Double, strength: Double)],
    offsets: [Double],
  ) -> [Double] {
    var runs: [Run] = []
    for (index, want) in wanted.enumerated() {
      var run = Run(
        sum: (want.middle - offsets[index]) * want.strength,
        strength: want.strength,
        count: 1,
      )
      while let last = runs.last, last.middle > run.middle {
        run = Run(
          sum: last.sum + run.sum,
          strength: last.strength + run.strength,
          count: last.count + run.count,
        )
        runs.removeLast()
      }
      runs.append(run)
    }

    var middles: [Double] = []
    for run in runs {
      for _ in 0 ..< run.count {
        middles.append(run.middle + offsets[middles.count])
      }
    }

    return middles
  }
}

/// Nodes side by side in a rank that move as one.
private struct Run {
  var sum: Double
  var strength: Double
  var count: Int

  var middle: Double {
    sum / strength
  }
}
