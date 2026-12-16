import CoreDiagram
import CoreGeometry
import CoreLayout

/// Where Tidy Up puts the block of tidied shapes, laid out among themselves, in the scene they
/// were drawn in. When the block, put at the old bounds' top-left corner, would leave every
/// tidied shape where it is drawn (to within a millionth of a point), it stays there, however
/// near anything stands. Otherwise the spots tried are the block centred where the tidied
/// shapes' bounds were centred, then anchored to a corner or the middle of a side of those
/// bounds, the same corner or middle of the block on it, nearest centre first, ties in the
/// order left, right, top, bottom, top-left, top-right, bottom-left, bottom-right; and the spot
/// the scene's room search gives a new rectangle of the block's size around the old centre.
///
/// First the spots in order and then the search's spot are tried keeping the full room (the box
/// gap from boxes and groups, the notes' own room from cards); then the same again keeping none
/// but overlapping nothing (`TidyRoom`, `TidyClearance`). With none found, the block goes to
/// the spot in order, the old top-left last, that overlaps least, the earliest of those that
/// overlap as little.
struct TidyPlacement {
  /// The scene the tidied shapes are drawn in.
  let scene: DiagramScene

  /// The stored diagram the scene draws.
  let diagram: Diagram

  /// The shapes being tidied.
  let tidied: Set<ItemIdentifier>

  /// The notes that find room again once the shapes are placed.
  let finding: Set<ItemIdentifier>

  /// Each tidied shape's frame in the layout of only the tidied shapes.
  let laidFrames: [ItemIdentifier: Rect]

  /// How far a spot may come within the box gap and still count as clear: room for rounding.
  static let give = 0.5

  /// How far a spot may pass over another and still only touch it: room for rounding.
  static let touch = 0.000_001

  /// The anchors after the centred spot, as shares of the difference in size taken off the old
  /// top-left, across and down: left, right, top, bottom, then the corners.
  private static let anchors: [(across: Double, down: Double)] = [
    (0, 0.5), (1, 0.5), (0.5, 0), (0.5, 1), (0, 0), (1, 0), (0, 1), (1, 1),
  ]

  /// The top-left corner the block, laid out as the rectangle, goes to in place of the old
  /// bounds.
  func origin(
    of laid: Rect,
    replacing old: Rect,
  ) -> Point {
    guard !isInPlace(laid, at: old.origin) else {
      return old.origin
    }

    let check = TidyClearance(placement: self, laid: laid)
    let spots = candidates(of: laid.size, replacing: old)
    var found: Point??
    for room in [TidyRoom.full, .touching] {
      let clear = spots.first { spot in
        check.isClear(spot, keeping: room)
      }
      if let spot = clear {
        return spot
      }
      let search = found ?? searched(for: laid.size, around: old.center)
      found = search
      if let search, check.isClear(search, keeping: room) {
        return search
      }
    }
    return Self.leastOverlapping(spots + [old.origin], by: check)
  }

  /// The spot that overlaps least, the earliest of those that overlap as little.
  private static func leastOverlapping(
    _ spots: [Point],
    by check: TidyClearance,
  ) -> Point {
    var best: (spot: Point, overlap: Double)?
    for spot in spots {
      let overlap = check.overlap(at: spot)
      if best.map({ overlap < $0.overlap }) ?? true {
        best = (spot, overlap)
      }
    }
    return best?.spot ?? .zero
  }

  /// Whether every tidied shape, with the block's top-left corner at the origin, lands where the
  /// scene draws it, to within a millionth of a point.
  private func isInPlace(
    _ laid: Rect,
    at origin: Point,
  ) -> Bool {
    let drawn = Dictionary(
      scene.shapes.map { shape in
        (shape.id, shape.frame)
      },
      uniquingKeysWith: { first, _ in first },
    )
    return laidFrames.allSatisfy { shape, frame in
      guard let now = drawn[shape] else {
        return false
      }

      return abs(frame.minX - laid.minX + origin.x - now.minX) < 0.000_001
        && abs(frame.minY - laid.minY + origin.y - now.minY) < 0.000_001
        && abs(frame.size.width - now.size.width) < 0.000_001
        && abs(frame.size.height - now.size.height) < 0.000_001
    }
  }

  /// The centred spot, then the eight anchored spots, nearest centre first, ties in the stated
  /// order. Each is the old top-left moved by a share of the difference in size.
  private func candidates(
    of size: Size,
    replacing old: Rect,
  ) -> [Point] {
    let across = size.width - old.size.width
    let down = size.height - old.size.height
    let ordered = Self.anchors.enumerated().sorted { first, second in
      let one = Self.distance(of: first.element, across: across, down: down)
      let other = Self.distance(of: second.element, across: across, down: down)
      return (one, first.offset) < (other, second.offset)
    }
    let centred = Point(x: old.minX - across * 0.5, y: old.minY - down * 0.5)
    return [centred] + ordered.map { anchor in
      Point(x: old.minX - across * anchor.element.across, y: old.minY - down * anchor.element.down)
    }
  }

  /// How far the block's centre ends from the old centre at the anchor.
  private static func distance(
    of anchor: (across: Double, down: Double),
    across: Double,
    down: Double,
  ) -> Double {
    let sideways = across * (anchor.across - 0.5)
    let upright = down * (anchor.down - 0.5)
    return (sideways * sideways + upright * upright).squareRoot()
  }

  /// The spot the scene's room search gives a new rectangle of the size around the point, in
  /// the scene without the tidied shapes, the frames that hold them, the connectors with a
  /// tidied end and the notes that find room again.
  private func searched(
    for size: Size,
    around centre: Point,
  ) -> Point? {
    let holders = TidyClearance.holders(of: tidied, in: diagram)
    var withTidiedEnd: Set<ItemIdentifier> = []
    for connector in diagram.connectors {
      if tidied.contains(connector.from) || tidied.contains(connector.to) {
        withTidiedEnd.insert(connector.id)
      }
    }
    let around = DiagramScene(
      shapes: scene.shapes.filter { shape in
        !tidied.contains(shape.id) && !holders.contains(shape.id)
      },
      connectors: scene.connectors.filter { connector in
        !withTidiedEnd.contains(connector.id)
      },
      notes: scene.notes.filter { note in
        !finding.contains(note.id)
      },
      figures: scene.figures,
      bounds: nil,
    )
    return around.insertionOrigin(for: size, around: centre, of: diagram)
  }
}
