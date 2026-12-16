/// Which groups hold which boxes, worked out from each box's container.
enum GroupTree {
  /// For each box, the groups that hold it, the nearest first. A container that names no
  /// box, names the box itself or comes round in a loop ends the list.
  static func holders(of containers: [Int?]) -> [[Int]] {
    containers.indices.map { box in
      var chain: [Int] = []
      var next = containers[box]
      while
        let group = next,
        containers.indices.contains(group),
        group != box,
        !chain.contains(group)
      {
        chain.append(group)
        next = containers[group]
      }

      return chain
    }
  }

  /// Whether each box is a group: one that holds at least one box.
  static func isGroup(holders: [[Int]]) -> [Bool] {
    var isGroup = Array(repeating: false, count: holders.count)
    for chain in holders {
      if let nearest = chain.first {
        isGroup[nearest] = true
      }
    }

    return isGroup
  }
}
