/// An order of a part's boxes that as many of its links as can be run along. A link that runs
/// the other way is drawn against the flow, which is what breaks every loop of links.
struct FlowOrder {
  /// The boxes, first to last.
  let boxes: [Int]

  /// Each box's place in the order.
  private let places: [Int]

  /// Takes boxes nothing leaves to the back and boxes nothing arrives at to the front, and
  /// when every box left is in a loop, takes the one more links leave than arrive at to the
  /// front. Ties go to the box given first.
  init(
    boxCount: Int,
    links: [ArrangementLink],
  ) {
    var remaining = RemainingBoxes(boxCount: boxCount, links: links)
    var front: [Int] = []
    var back: [Int] = []

    while !remaining.isEmpty {
      while let box = remaining.firstWithNothingLeaving {
        back.append(box)
        remaining.remove(box)
      }
      while let box = remaining.firstWithNothingArriving {
        front.append(box)
        remaining.remove(box)
      }
      if let box = remaining.leavingMost {
        front.append(box)
        remaining.remove(box)
      }
    }

    let boxes = front + back.reversed()
    var places = Array(repeating: 0, count: boxCount)
    for (place, box) in boxes.enumerated() {
      places[box] = place
    }

    self.boxes = boxes
    self.places = places
  }

  /// The link's two ends, the one earlier in the order first.
  func step(along link: ArrangementLink) -> (from: Int, to: Int) {
    places[link.from] < places[link.to]
      ? (from: link.from, to: link.to)
      : (from: link.to, to: link.from)
  }
}

/// The boxes not yet taken into the order, and how many links to other such boxes leave and
/// arrive at each.
private struct RemainingBoxes {
  private var isRemaining: [Bool]
  private var leaving: [Int]
  private var arriving: [Int]
  private var count: Int
  private let links: [ArrangementLink]

  var isEmpty: Bool {
    count < 1
  }

  var firstWithNothingLeaving: Int? {
    isRemaining.indices.first { box in
      isRemaining[box] && leaving[box] < 1
    }
  }

  var firstWithNothingArriving: Int? {
    isRemaining.indices.first { box in
      isRemaining[box] && arriving[box] < 1
    }
  }

  /// The box more links leave than arrive at, by the widest margin; the first of equals.
  var leavingMost: Int? {
    var best: Int?
    var widest = Int.min
    for box in isRemaining.indices where isRemaining[box] {
      let margin = leaving[box] - arriving[box]
      if margin > widest {
        best = box
        widest = margin
      }
    }

    return best
  }

  init(
    boxCount: Int,
    links: [ArrangementLink],
  ) {
    var leaving = Array(repeating: 0, count: boxCount)
    var arriving = leaving
    for link in links {
      leaving[link.from] += 1
      arriving[link.to] += 1
    }

    isRemaining = Array(repeating: true, count: boxCount)
    count = boxCount
    self.leaving = leaving
    self.arriving = arriving
    self.links = links
  }

  mutating func remove(_ box: Int) {
    isRemaining[box] = false
    count -= 1
    for link in links where link.from == box && isRemaining[link.to] {
      arriving[link.to] -= 1
    }
    for link in links where link.to == box && isRemaining[link.from] {
      leaving[link.from] -= 1
    }
  }
}
