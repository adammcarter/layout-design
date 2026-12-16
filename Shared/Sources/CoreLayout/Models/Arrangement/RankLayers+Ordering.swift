extension RankLayers {
  /// How many pairs of stretches cross between one rank and the next, over every rank.
  var crossings: Int {
    var places = Array(repeating: 0, count: nodeCount)
    for rank in ranks {
      for (place, node) in rank.enumerated() {
        places[node] = place
      }
    }

    return stretches.reduce(0) { sum, between in
      sum + Self.crossings(of: between, places: places)
    }
  }

  /// Orders each rank so that few stretches cross. Starting from the order given, each rank
  /// in turn is put in the order of where its nodes' neighbours sit in the rank before,
  /// sweeping along the flow and then back, and the order with the fewest crossings is kept.
  mutating func untangle() {
    var best = ranks
    var fewest = crossings

    for sweep in 0 ..< ArrangementMetrics.orderingSweeps where fewest > 0 {
      if sweep.isMultiple(of: 2) {
        for rank in ranks.indices.dropFirst() {
          order(rank, byRank: rank - 1, joinedBy: rank - 1)
        }
      } else {
        for rank in ranks.indices.dropLast().reversed() {
          order(rank, byRank: rank + 1, joinedBy: rank)
        }
      }

      let found = crossings
      if found < fewest {
        best = ranks
        fewest = found
      }
    }

    ranks = best
  }

  /// Puts a rank's nodes in the order of the average place of their neighbours in the rank
  /// beside it, each taken where on the neighbour the stretch ends, less where on the node
  /// itself it starts. A node with no neighbour there keeps its place, and so do equals.
  private mutating func order(
    _ rank: Int,
    byRank still: Int,
    joinedBy between: Int,
  ) {
    var places = Array(repeating: 0, count: nodeCount)
    for (place, node) in ranks[still].enumerated() {
      places[node] = place
    }

    var sums = Array(repeating: 0.0, count: nodeCount)
    var counts = Array(repeating: 0, count: nodeCount)
    for (stretch, shift) in zip(stretches[between], shifts[between]) {
      let isLower = still < rank
      let moving = isLower ? stretch.lower : stretch.upper
      let neighbour = isLower ? stretch.upper : stretch.lower
      let reach = isLower ? shift.upper - shift.lower : shift.lower - shift.upper
      sums[moving] += Double(places[neighbour]) + reach
      counts[moving] += 1
    }

    let keyed = ranks[rank].enumerated().map { place, node in
      (
        node: node,
        key: counts[node] > 0 ? sums[node] / Double(counts[node]) : Double(place),
      )
    }
    ranks[rank] = keyed.enumerated()
      .sorted { first, second in
        (first.element.key, first.offset) < (second.element.key, second.offset)
      }
      .map(\.element.node)
  }

  private static func crossings(
    of stretches: [(upper: Int, lower: Int)],
    places: [Int],
  ) -> Int {
    var count = 0
    for (index, first) in stretches.enumerated() {
      for second in stretches.dropFirst(index + 1) {
        let above = places[first.upper] - places[second.upper]
        let below = places[first.lower] - places[second.lower]
        if above * below < 0 {
          count += 1
        }
      }
    }

    return count
  }
}
