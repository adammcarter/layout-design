import CoreGeometry

/// A family of grouped diagrams made from a seed: 3 to 5 groups, some one deep inside an
/// earlier one, 16 to 30 boxes and groups in all, links mostly forward through the list and
/// some inside one group. The same seed always makes the same diagram. None has a placement
/// by today's library, so a diagram of the family is judged on its own numbers only.
enum GeneratedGroupedDiagram {
  /// The 48 diagrams of the family, seeds 1 to 48.
  static let family: [GroupedSample] = (1 ... 48).map { seed in
    diagram(seed: UInt64(seed))
  }

  /// The widths and heights a box of the family takes, as the app's own kinds of box do.
  private static let widths: [Double] = [120, 125, 176, 183]
  private static let heights: [Double] = [44, 60]

  /// The diagram made from one seed, named `generated` and the seed.
  static func diagram(seed: UInt64) -> GroupedSample {
    var numbers = SeededNumbers(seed: seed)
    let total = numbers.next(in: 16 ... 30)
    let groupCount = numbers.next(in: 3 ... 5)
    let containers = containers(total: total, groupCount: groupCount, numbers: &numbers)
    let leaves = Array(groupCount ..< total)
    var sizes = Array(repeating: Size.zero, count: groupCount)
    for _ in leaves {
      sizes.append(
        Size(
          width: widths[numbers.next(in: 0 ... 3)],
          height: heights[numbers.next(in: 0 ... 1)],
        ),
      )
    }

    return GroupedSample(
      name: "generated\(seed)",
      isHeldOut: false,
      sizes: sizes,
      containers: containers,
      links: links(between: leaves, containers: containers, numbers: &numbers),
      todayDown: [],
      todayRight: [],
    )
  }

  /// The group that holds each box: the groups come first in the list, some of them one deep
  /// inside an earlier group that is in none; each group holds at least one box, and most
  /// other boxes are in a group.
  private static func containers(
    total: Int,
    groupCount: Int,
    numbers: inout SeededNumbers,
  ) -> [Int?] {
    var containers = Array(repeating: Int?.none, count: total)
    for group in 1 ..< groupCount where numbers.chance(30) {
      let outer = numbers.next(in: 0 ... group - 1)
      if containers[outer] == nil {
        containers[group] = outer
      }
    }
    for (place, leaf) in (groupCount ..< total).enumerated() {
      if place < groupCount {
        containers[leaf] = place
      } else if numbers.chance(70) {
        containers[leaf] = numbers.next(in: 0 ... groupCount - 1)
      }
    }

    return containers
  }

  /// Links between boxes that hold nothing: each box after the first takes up to two links
  /// from earlier boxes, often from one in its own group, a few labelled and a few the other
  /// way round; never the same link twice.
  private static func links(
    between leaves: [Int],
    containers: [Int?],
    numbers: inout SeededNumbers,
  ) -> [SampleLink] {
    var links: [SampleLink] = []
    var seen = Set<[Int]>()
    for (place, leaf) in leaves.enumerated() where place > 0 {
      let count = numbers.chance(35) ? 2 : (numbers.chance(85) ? 1 : 0)
      for _ in 0 ..< count {
        var from = leaves[numbers.next(in: 0 ... place - 1)]
        if numbers.chance(40) {
          let same = leaves[..<place].filter { other in
            containers[other] == containers[leaf]
          }
          if !same.isEmpty {
            from = same[numbers.next(in: 0 ... same.count - 1)]
          }
        }
        guard seen.insert([from, leaf]).inserted else {
          continue
        }

        let label = numbers.chance(30) ? Size(width: 48, height: 22) : .zero
        let isReversed = numbers.chance(5)
        links.append(
          SampleLink(from: isReversed ? leaf : from, to: isReversed ? from : leaf, label: label),
        )
      }
    }

    return links
  }
}

/// A plain linear congruential sequence of numbers, the same for the same seed.
struct SeededNumbers {
  private var state: UInt64

  init(seed: UInt64) {
    state = seed &* 2_654_435_761 &+ 12345
    _ = nextRaw()
  }

  /// A number in the range, every number about as likely.
  mutating func next(in range: ClosedRange<Int>) -> Int {
    range.lowerBound + Int(nextRaw() % UInt64(range.count))
  }

  /// Whether a chance of the given percent comes up.
  mutating func chance(_ percent: Int) -> Bool {
    next(in: 0 ... 99) < percent
  }

  private mutating func nextRaw() -> UInt64 {
    state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
    return state >> 33
  }
}
