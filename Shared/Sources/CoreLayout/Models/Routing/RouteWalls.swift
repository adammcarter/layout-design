import CoreGeometry

/// Which rectangles each link has to go round: every one that is not open, and every open
/// one that is neither an end of the link nor holds one.
struct RouteWalls {
  private let boxes: [RoutingBox]

  /// For each rectangle, the rectangles that hold it, the nearest first.
  private let holders: [[Int]]

  /// The rectangles no link runs through.
  let solids: [Rect]

  init(boxes: [RoutingBox]) {
    self.boxes = boxes
    holders = ContainerChains.holders(of: boxes.map(\.container))
    solids = boxes.filter { !$0.isOpen }.map(\.frame)
  }

  /// The places of the open rectangles that are closed to a link, rising.
  func closed(to link: RoutingLink) -> [Int] {
    guard boxes.indices.contains(link.from), boxes.indices.contains(link.to) else {
      return []
    }

    let own = [link.from, link.to] + holders[link.from] + holders[link.to]
    return boxes.indices.filter { place in
      boxes[place].isOpen && !own.contains(place)
    }
  }

  /// Where the rectangles at those places sit: the open rectangles closed to a link are what
  /// it goes round besides `solids`, its own two among them.
  func frames(of places: [Int]) -> [Rect] {
    places.map { boxes[$0].frame }
  }

  /// The rectangles in a link's way: every one it goes round but its own two.
  func others(for link: RoutingLink) -> [Rect] {
    let closed = closed(to: link)

    return boxes.indices
      .filter { place in
        place != link.from && place != link.to && (!boxes[place].isOpen || closed.contains(place))
      }
      .map { boxes[$0].frame }
  }
}
