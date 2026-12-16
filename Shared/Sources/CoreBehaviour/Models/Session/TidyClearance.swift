import CoreDiagram
import CoreGeometry
import CoreLayout

/// Whether a spot for Tidy Up's block is clear, as `TidyPlacement` sets out, worked out once for
/// a placement and the block as laid out.
struct TidyClearance {
  /// The block as laid out, at the layout's own origin.
  private let laid: Rect

  /// Each tidied shape's frame in the layout.
  private let laidFrames: [ItemIdentifier: Rect]

  /// Every obstacle's frame or card, by its item, and whether it is a note's card.
  private let obstacles: [TidyObstacle]

  /// Each wrapping frame that holds a tidied shape, innermost first, with every shape it holds
  /// and every note on one of them.
  private let wrapping: [(frame: ItemIdentifier, held: Set<ItemIdentifier>)]

  /// The frame of each frame of its own size that holds a tidied shape.
  private let sized: [Rect]

  /// Every shape's frame where the scene drew it.
  private let frames: [ItemIdentifier: Rect]

  /// The shapes each frame holds directly.
  private let children: [ItemIdentifier: [ItemIdentifier]]

  init(
    placement: TidyPlacement,
    laid: Rect,
  ) {
    let diagram = placement.diagram
    let holders = Self.holders(of: placement.tidied, in: diagram)
    self.laid = laid
    laidFrames = placement.laidFrames
    var frames: [ItemIdentifier: Rect] = [:]
    for shape in placement.scene.shapes {
      frames[shape.id] = shape.frame
    }
    self.frames = frames
    obstacles = Self.obstacles(of: placement, besides: holders)
    var children: [ItemIdentifier: [ItemIdentifier]] = [:]
    for shape in diagram.shapes {
      if let container = shape.container {
        children[container, default: []].append(shape.id)
      }
    }
    self.children = children
    let nesting = ShapeNesting(diagram.shapes)
    let holding = diagram.shapes.filter { shape in
      holders.contains(shape.id)
    }
    wrapping = Self.wrapping(holding.filter(nesting.isWrapping), in: diagram)
    sized = holding.filter { shape in
      !nesting.isWrapping(shape)
    }.compactMap { shape in
      frames[shape.id]
    }
  }

  /// Every frame that holds a tidied shape, directly or through other frames.
  static func holders(
    of tidied: Set<ItemIdentifier>,
    in diagram: Diagram,
  ) -> Set<ItemIdentifier> {
    let nesting = ShapeNesting(diagram.shapes)
    var holders: Set<ItemIdentifier> = []
    for shape in tidied {
      holders.formUnion(nesting.holders(of: shape))
    }
    return holders.subtracting(tidied)
  }

  /// Every shape drawn that is neither tidied nor one of the holders, every note card that does not
  /// find room again, and every figure's card, kept clear of as a card.
  private static func obstacles(
    of placement: TidyPlacement,
    besides holders: Set<ItemIdentifier>,
  ) -> [TidyObstacle] {
    let shapes = placement.scene.shapes.filter { shape in
      !placement.tidied.contains(shape.id) && !holders.contains(shape.id)
    }.map { shape in
      TidyObstacle(item: shape.id, frame: shape.frame, isCard: false)
    }
    let cards = placement.scene.notes.filter { note in
      !placement.finding.contains(note.id)
    }.map { note in
      TidyObstacle(item: note.id, frame: note.frame, isCard: true)
    }
    let figures = placement.scene.figures.map { figure in
      TidyObstacle(item: figure.id, frame: figure.frame, isCard: true)
    }
    return shapes + cards + figures
  }

  /// The wrapping frames, innermost first, each with every shape it holds and every note on
  /// one of them.
  private static func wrapping(
    _ frames: [DiagramShape],
    in diagram: Diagram,
  ) -> [(frame: ItemIdentifier, held: Set<ItemIdentifier>)] {
    let nesting = ShapeNesting(diagram.shapes)
    var ends: [ItemIdentifier: [ItemIdentifier]] = [:]
    for connector in diagram.connectors {
      ends[connector.id] = [connector.from, connector.to]
    }
    return frames.map { frame in
      let shapes = Set(diagram.shapes.map(\.id).filter { item in
        item != frame.id && nesting.holders(of: item).contains(frame.id)
      })
      let notes = diagram.notes.filter { note in
        guard let item = note.pinnedTo else {
          return false
        }

        return (ends[item] ?? [item]).contains { end in
          shapes.contains(end)
        }
      }.map(\.id)
      return (frame: frame.id, held: shapes.union(notes))
    }.sorted { first, second in
      let one = nesting.chain(of: first.frame).count
      let other = nesting.chain(of: second.frame).count
      return (one, first.frame.rawValue) > (other, second.frame.rawValue)
    }
  }

  /// Whether the block, with its top-left corner at the origin, keeps the room asked: with
  /// `.full`, `Arrangement.boxGap` from every box and group and the notes' own room
  /// (`RoomMetrics.breathingRoom`) from every card, less the give; with `.touching`, it only
  /// overlaps nothing. Either way every wrapping frame that holds a tidied shape, wrapped again
  /// round its children, keeps the same room from what it does not hold, and the block lies
  /// inside every sized frame that holds a tidied shape, less its padding.
  func isClear(
    _ origin: Point,
    keeping room: TidyRoom,
  ) -> Bool {
    let block = Rect(origin: origin, size: laid.size)
    guard Self.keepsRoom(room, block, from: obstacles) else {
      return false
    }

    guard sized.allSatisfy({ frame in Self.holds(frame, block) }) else {
      return false
    }

    var moved = frames
    for (shape, frame) in laidFrames {
      moved[shape] = Rect(
        x: frame.minX - laid.minX + origin.x,
        y: frame.minY - laid.minY + origin.y,
        width: frame.size.width,
        height: frame.size.height,
      )
    }
    for (frame, held) in wrapping {
      let inside = children[frame, default: []].compactMap { child in
        moved[child]
      }
      guard let contents = CanvasSession.union(of: inside) else {
        continue
      }

      let wrapped = ShapeMetrics.frame(wrapping: contents)
      moved[frame] = wrapped
      let outside = obstacles.filter { obstacle in
        !held.contains(obstacle.item)
      }
      guard Self.keepsRoom(room, wrapped, from: outside) else {
        return false
      }
    }
    return true
  }

  /// How badly the block overlaps with its top-left corner at the origin: the area it shares
  /// with every obstacle, and the area of it outside every sized frame that holds a tidied
  /// shape, less that frame's padding.
  func overlap(at origin: Point) -> Double {
    let block = Rect(origin: origin, size: laid.size)
    let area = block.size.width * block.size.height
    let shared = obstacles.reduce(0) { total, obstacle in
      total + Self.sharedArea(block, obstacle.frame)
    }
    let padding = ShapeMetrics.framePaddings
    let outside = sized.reduce(0) { total, frame in
      let inner = Rect(
        x: frame.minX + padding.left,
        y: frame.minY + padding.top,
        width: frame.size.width - padding.left - padding.right,
        height: frame.size.height - padding.top - padding.bottom,
      )
      return total + area - Self.sharedArea(block, inner)
    }
    return shared + outside
  }

  /// The area the two rectangles share; none when they do not overlap.
  private static func sharedArea(
    _ one: Rect,
    _ other: Rect,
  ) -> Double {
    let width = min(one.maxX, other.maxX) - max(one.minX, other.minX)
    let height = min(one.maxY, other.maxY) - max(one.minY, other.minY)
    return max(width, 0) * max(height, 0)
  }

  /// Whether the rectangle keeps the room asked from every obstacle.
  private static func keepsRoom(
    _ room: TidyRoom,
    _ rect: Rect,
    from others: [TidyObstacle],
  ) -> Bool {
    others.allSatisfy { other in
      let frame = other.frame
      let gap = max(
        max(rect.minX - frame.maxX, frame.minX - rect.maxX),
        max(rect.minY - frame.maxY, frame.minY - rect.maxY),
      )
      switch room {
      case .full:
        let clearance = other.isCard ? RoomMetrics.breathingRoom : Arrangement.boxGap
        return gap >= clearance - TidyPlacement.give
      case .touching:
        return gap >= -TidyPlacement.touch
      }
    }
  }

  /// Whether the sized frame, less its padding, holds the block, give or take the give.
  private static func holds(
    _ frame: Rect,
    _ block: Rect,
  ) -> Bool {
    let padding = ShapeMetrics.framePaddings
    let give = TidyPlacement.give
    return block.minX >= frame.minX + padding.left - give
      && block.minY >= frame.minY + padding.top - give
      && block.maxX <= frame.maxX - padding.right + give
      && block.maxY <= frame.maxY - padding.bottom + give
  }
}
