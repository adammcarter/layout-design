/// A part's ranks set out in lines across the flow. A fan's ends wrap: a rank of more boxes
/// than `ArrangementMetrics.longestUnwrappedRank`, with no link on to a later rank and every
/// link into it from one node, that reaches further across the flow than the wrap reach
/// wraps onto several lines, in order, each as long as the reach lets it be. Every other rank
/// is one line, so no wrapped line can make two links cross.
struct RankWrap {
  /// The nodes of each line, in order across the flow, the lines in order along it.
  private(set) var lines: [[Int]] = []

  /// The rank each line is part of.
  private(set) var rankOfLine: [Int] = []

  /// The line each box is in.
  private(set) var lineOfBox: [Int] = []

  private let boxCount: Int
  private let breadths: [Double]

  /// The breadths are the boxes', across the flow; a point a link passes through has none.
  /// The stretches are those between each rank and the next, each from its node in the
  /// earlier rank.
  init(
    ranks: [[Int]],
    stretches: [[(upper: Int, lower: Int)]],
    boxCount: Int,
    breadths: [Double],
    reach: Double,
  ) {
    self.boxCount = boxCount
    self.breadths = breadths

    lineOfBox = Array(repeating: 0, count: boxCount)
    for (rank, nodes) in ranks.enumerated() {
      let isFanEnd = Self.isFanEnd(rank, stretches: stretches)
      for line in wrapped(nodes, reach: isFanEnd ? reach : nil) {
        for node in line where node < boxCount {
          lineOfBox[node] = lines.count
        }
        lines.append(line)
        rankOfLine.append(rank)
      }
    }
  }

  /// How far across the flow a line may reach: as far as the drawing of boxes that take this
  /// much room in all, gaps included, would be across at `ArrangementMetrics.packedShape`.
  static func reach(
    forRoom room: Double,
    flow: ArrangementFlow,
  ) -> Double {
    let shape = ArrangementMetrics.packedShape
    return (flow == .down ? room * shape : room / shape).squareRoot()
  }

  /// Whether a rank holds a fan's ends: no link runs on from it, and every link into it
  /// comes from one node.
  private static func isFanEnd(
    _ rank: Int,
    stretches: [[(upper: Int, lower: Int)]],
  ) -> Bool {
    let isLast = !stretches.indices.contains(rank) || stretches[rank].isEmpty
    let into = rank > 0 && stretches.indices.contains(rank - 1) ? stretches[rank - 1] : []
    let first = into.first?.upper
    return isLast && into.allSatisfy { $0.upper == first }
  }

  /// A rank's nodes in lines, each line as long as the reach lets it be; one line with no
  /// reach, or when the rank is short enough never to wrap. A line breaks only before a box,
  /// and only once it holds one.
  private func wrapped(
    _ rank: [Int],
    reach limit: Double?,
  ) -> [[Int]] {
    let isLong = rank.count { $0 < boxCount } > ArrangementMetrics.longestUnwrappedRank
    guard let limit, isLong else {
      return [rank]
    }

    var lines: [[Int]] = [[]]
    var reach = 0.0
    for node in rank {
      let line = lines[lines.count - 1]
      guard let last = line.last else {
        lines[lines.count - 1] = [node]
        reach = breadth(of: node)
        continue
      }

      let grown = reach + gap(between: last, and: node) + breadth(of: node)
      let holdsBox = line.contains { $0 < boxCount }
      if node < boxCount, holdsBox, grown > limit + ArrangementMetrics.wrapSlack {
        lines.append([node])
        reach = breadth(of: node)
      } else {
        lines[lines.count - 1].append(node)
        reach = grown
      }
    }

    return lines
  }

  private func breadth(of node: Int) -> Double {
    node < boxCount ? breadths[node] : 0
  }

  /// The gap between two nodes side by side, as `RankSpreader` keeps it.
  private func gap(
    between first: Int,
    and second: Int,
  ) -> Double {
    let passing = [first, second].count { $0 >= boxCount }
    return [
      ArrangementMetrics.boxGap,
      ArrangementMetrics.linkGap,
      ArrangementMetrics.laneGap,
    ][passing]
  }
}
