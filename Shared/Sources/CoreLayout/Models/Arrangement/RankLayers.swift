/// A part's boxes set out in ranks along the flow, with a point in every rank that a link
/// passes through on its way to a later one, so the link has a place kept clear for it there.
struct RankLayers {
  /// The nodes of each rank, in order across the flow. A node below `boxCount` is the box
  /// in that place; the rest are points a link passes through.
  var ranks: [[Int]]

  /// The stretches of links between each rank and the next, each from its node in the
  /// earlier rank to its node in the later one.
  private(set) var stretches: [[(upper: Int, lower: Int)]]

  /// For each stretch, where across its two nodes it starts and ends, each as a share of the
  /// node's breadth from its middle: what its link's shift gives at the link's own ends, none
  /// at a point a link passes through.
  private(set) var shifts: [[(upper: Double, lower: Double)]]

  /// For each step, the node its link reaches first: the box it ends at, or its point in
  /// the rank after the one it starts in.
  private(set) var firstStops: [Int]

  let boxCount: Int
  private(set) var nodeCount: Int

  /// Each rank starts in the order its nodes are met when the steps are followed from each
  /// box in turn, a box's own steps in the order given, so that what a box leads to starts
  /// out beside what its neighbours lead to. Each step's shift is where on its two boxes it
  /// starts and ends.
  init(
    rankOfBox: [Int],
    steps: [(from: Int, to: Int)],
    shifts: [(from: Double, to: Double)],
  ) {
    let rankCount = (rankOfBox.max() ?? -1) + 1
    ranks = Array(repeating: [], count: rankCount)
    stretches = Array(repeating: [], count: max(rankCount - 1, 0))
    self.shifts = stretches.map { _ in
      []
    }
    firstStops = steps.map(\.to)
    boxCount = rankOfBox.count
    nodeCount = rankOfBox.count

    var stepsFrom = Array(repeating: [Int](), count: boxCount)
    for (place, step) in steps.enumerated() {
      stepsFrom[step.from].append(place)
    }

    var isMet = Array(repeating: false, count: boxCount)
    for first in 0 ..< boxCount where !isMet[first] {
      isMet[first] = true
      ranks[rankOfBox[first]].append(first)

      var trail = [(box: first, taken: 0)]
      while let last = trail.last {
        guard last.taken < stepsFrom[last.box].count else {
          trail.removeLast()
          continue
        }

        let place = stepsFrom[last.box][last.taken]
        let step = steps[place]
        trail[trail.count - 1].taken += 1
        if let stop = lay(step, shift: shifts[place], rankOfBox: rankOfBox) {
          firstStops[place] = stop
        }

        if !isMet[step.to] {
          isMet[step.to] = true
          ranks[rankOfBox[step.to]].append(step.to)
          trail.append((box: step.to, taken: 0))
        }
      }
    }
  }

  /// Adds a step's stretches, with a point in every rank it passes through; returns the
  /// first of those points, if there is one.
  private mutating func lay(
    _ step: (from: Int, to: Int),
    shift: (from: Double, to: Double),
    rankOfBox: [Int],
  ) -> Int? {
    let first = nodeCount
    var upper = step.from
    var upperShift = shift.from
    for rank in rankOfBox[step.from] + 1 ..< rankOfBox[step.to] {
      ranks[rank].append(nodeCount)
      stretches[rank - 1].append((upper: upper, lower: nodeCount))
      shifts[rank - 1].append((upper: upperShift, lower: 0))
      upper = nodeCount
      upperShift = 0
      nodeCount += 1
    }

    stretches[rankOfBox[step.to] - 1].append((upper: upper, lower: step.to))
    shifts[rankOfBox[step.to] - 1].append((upper: upperShift, lower: shift.to))
    return nodeCount > first ? first : nil
  }
}
