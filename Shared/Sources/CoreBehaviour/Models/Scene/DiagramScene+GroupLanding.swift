import CoreDiagram
import CoreGeometry
import CoreLayout

extension DiagramScene.ShapeFrames {
  /// The first waiting shape, in order, held by a frame that wraps what it holds and already
  /// holds a shape with a saved place; none when no waiting shape is.
  func nextInGroup(
    _ waiting: [DiagramShape],
    in diagram: Diagram,
    nesting: ShapeNesting,
  ) -> Int? {
    waiting.firstIndex { shape in
      !placedSiblings(of: shape, in: diagram, nesting: nesting).isEmpty
    }
  }

  /// A spot for a block of shapes led by `shape`, with its group, when the frame that holds it
  /// wraps what it holds and already holds a shape with a saved place: 40 past the far end of the
  /// line they run in, the block's first shape centred on the last of them, else 40 before the
  /// near end, else 40 to either side of the last, else the clear spot beside them nearest the
  /// first; none when no spot is clear. A spot is clear when the whole block keeps the box gap to
  /// every other shape and placed figure's card, and
  /// the group's frame, grown round it, covers nothing outside the group. Shapes run in a row
  /// when their centres spread wider than tall, and a lone shape across the flow.
  func spotInGroup(
    for shape: DiagramShape,
    block: LandingBlock,
    in diagram: Diagram,
    nesting: ShapeNesting,
    figureCards: [Rect],
  ) -> Point? {
    let members = placedSiblings(of: shape, in: diagram, nesting: nesting)
    guard let parent = shape.container, let first = members.first else {
      return nil
    }

    let size = block.size
    let bounds = members.dropFirst().reduce(first) { bounds, member in
      bounds.union(member)
    }
    let holders = nesting.holders(of: shape.id)
    let others = diagram.shapes.filter { other in
      !holders.contains(other.id)
    }.compactMap { other in
      frames[other.id]
    } + figureCards
    let outside = diagram.shapes.filter { other in
      !nesting.holders(of: other.id).contains(parent)
    }.compactMap { other in
      frames[other.id]
    } + figureCards

    let isClear = { (origin: Point) -> Bool in
      let card = Rect(origin: origin, size: size)
      let grown = ShapeMetrics.frame(wrapping: bounds.union(card))
      return others.allSatisfy { other in
        Self.gap(between: card, and: other) >= Arrangement.boxGap - Self.give
      } && outside.allSatisfy { other in
        Self.gap(between: grown, and: other) > -Self.give
      }
    }

    let spots = Self.groupSpots(
      for: size,
      lead: block.lead,
      members: members,
      bounds: bounds,
      isRow: Self.isRow(members, flow: diagram.direction),
    )
    if let spot = spots.first(where: isClear) {
      return spot
    }

    let request = RoomRequest(
      size: size,
      anchor: bounds,
      stack: 0,
      preference: RoomPreference(origin: spots[0], clearance: Arrangement.boxGap),
    )
    return RoomSearch(walls: others).origins(for: [request]).first.flatMap { origin in
      isClear(origin) ? origin : nil
    }
  }

  /// The frames of the other shapes held by the frame that holds the shape, in the diagram's
  /// order, those landed so far included, when that frame wraps what it holds and one of them
  /// has a saved place; none otherwise, so a group of new shapes only goes past the drawing.
  private func placedSiblings(
    of shape: DiagramShape,
    in diagram: Diagram,
    nesting: ShapeNesting,
  ) -> [Rect] {
    guard
      let parent = shape.container,
      let group = diagram.shapes.first(where: { $0.id == parent }),
      nesting.isWrapping(group)
    else {
      return []
    }

    let siblings = diagram.shapes.filter { other in
      other.container == parent && other.id != shape.id
    }
    guard siblings.contains(where: { $0.position != nil }) else {
      return []
    }

    return siblings.compactMap { other in
      frames[other.id]
    }
  }

  /// Whether the shapes run in a row: their centres spread at least as wide as tall, or, for
  /// one shape, a row across a diagram flowing down.
  private static func isRow(
    _ members: [Rect],
    flow: FlowDirection,
  ) -> Bool {
    guard members.count > 1 else {
      return flow == .down
    }

    let across = members.map(\.center.x)
    let down = members.map(\.center.y)
    let wide = (across.max() ?? 0) - (across.min() ?? 0)
    let tall = (down.max() ?? 0) - (down.min() ?? 0)
    return wide >= tall
  }

  /// The spots tried in turn: past the far end of the line, before its near end, then either
  /// side of the last shape, each 40 out and centred on the shape it is beside.
  private static func groupSpots(
    for size: Size,
    lead: Rect,
    members: [Rect],
    bounds: Rect,
    isRow: Bool,
  ) -> [Point] {
    let gap = Arrangement.boxGap
    let last = members.enumerated().max { first, second in
      isRow
        ? (first.element.maxX, second.offset) < (second.element.maxX, first.offset)
        : (first.element.maxY, second.offset) < (second.element.maxY, first.offset)
    }?.element ?? bounds
    let start = members.enumerated().min { first, second in
      isRow
        ? (first.element.minX, first.offset) < (second.element.minX, second.offset)
        : (first.element.minY, first.offset) < (second.element.minY, second.offset)
    }?.element ?? bounds

    let across = { (beside: Rect) -> Double in
      beside.center.x - lead.size.width / 2 - lead.minX
    }
    let down = { (beside: Rect) -> Double in
      beside.center.y - lead.size.height / 2 - lead.minY
    }
    if isRow {
      return [
        Point(x: bounds.maxX + gap, y: down(last)),
        Point(x: bounds.minX - gap - size.width, y: down(start)),
        Point(x: across(last), y: bounds.maxY + gap),
        Point(x: across(last), y: bounds.minY - gap - size.height),
      ]
    }
    return [
      Point(x: across(last), y: bounds.maxY + gap),
      Point(x: across(start), y: bounds.minY - gap - size.height),
      Point(x: bounds.maxX + gap, y: down(last)),
      Point(x: bounds.minX - gap - size.width, y: down(last)),
    ]
  }
}
