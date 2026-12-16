/// Boxes joined to each other by links, directly or through other boxes, and those links.
struct ArrangementPart {
  /// Each box's place in the whole list, rising.
  let boxes: [Int]

  /// The links between the part's boxes, each end a place in `boxes`.
  let links: [ArrangementLink]

  /// Where each link's ends lie on its boxes, in the order of the links.
  let shifts: [LinkShift]

  /// Splits boxes into parts, in the order of each part's first box. Links that name a box
  /// outside the list, or join a box to itself, are left out.
  static func parts(
    boxCount: Int,
    links: [(link: ArrangementLink, shift: LinkShift)],
  ) -> [ArrangementPart] {
    let places = 0 ..< boxCount
    let keptLinks = links.filter { shifted in
      let link = shifted.link
      return places.contains(link.from) && places.contains(link.to) && link.from != link.to
    }
    let kept = keptLinks.map(\.link)
    let keptShifts = keptLinks.map(\.shift)
    let partOfBox = partNumbers(boxCount: boxCount, links: kept)
    let partCount = (partOfBox.max() ?? -1) + 1

    var boxes = Array(repeating: [Int](), count: partCount)
    var placeInPart = Array(repeating: 0, count: boxCount)
    for box in places {
      placeInPart[box] = boxes[partOfBox[box]].count
      boxes[partOfBox[box]].append(box)
    }

    var partLinks = Array(repeating: [ArrangementLink](), count: partCount)
    var partShifts = Array(repeating: [LinkShift](), count: partCount)
    for (link, shift) in zip(kept, keptShifts) {
      partShifts[partOfBox[link.from]].append(shift)
      partLinks[partOfBox[link.from]].append(
        ArrangementLink(
          from: placeInPart[link.from],
          to: placeInPart[link.to],
          label: link.label,
        ),
      )
    }

    return boxes.indices.map { part in
      ArrangementPart(boxes: boxes[part], links: partLinks[part], shifts: partShifts[part])
    }
  }

  /// The number of the part each box is in, parts numbered in the order of their first box.
  private static func partNumbers(
    boxCount: Int,
    links: [ArrangementLink],
  ) -> [Int] {
    var neighbours = Array(repeating: [Int](), count: boxCount)
    for link in links {
      neighbours[link.from].append(link.to)
      neighbours[link.to].append(link.from)
    }

    var numbers = Array(repeating: -1, count: boxCount)
    var count = 0
    for first in 0 ..< boxCount where numbers[first] < 0 {
      var waiting = [first]
      numbers[first] = count
      while let box = waiting.popLast() {
        for neighbour in neighbours[box] where numbers[neighbour] < 0 {
          numbers[neighbour] = count
          waiting.append(neighbour)
        }
      }
      count += 1
    }

    return numbers
  }
}
