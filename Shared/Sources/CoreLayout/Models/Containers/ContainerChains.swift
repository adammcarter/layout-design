/// Which boxes hold which, worked out from the container each box names.
enum ContainerChains {
  /// For each box, the boxes that hold it, the nearest first. A container that names no
  /// box or names its own box is taken as none, and so is the container of every box in a
  /// loop of containers, so every list ends.
  static func holders(of named: [Int?]) -> [[Int]] {
    let valid = named.indices.map { box -> Int? in
      guard let group = named[box], named.indices.contains(group), group != box else {
        return nil
      }

      return group
    }
    let containers = valid.indices.map { box -> Int? in
      var next = valid[box]
      for _ in valid.indices {
        guard let group = next, group != box else {
          break
        }

        next = valid[group]
      }
      return next == box ? nil : valid[box]
    }

    return containers.indices.map { box in
      var chain: [Int] = []
      var next = containers[box]
      while let group = next, chain.count < containers.count {
        chain.append(group)
        next = containers[group]
      }
      return chain
    }
  }
}
