import CoreDiagram
import CoreGeometry
import CoreLayout

extension DiagramScene.ShapeFrames {
  /// The other end of a connector, seen from one of its shapes, and the room its label takes.
  private struct Join {
    let other: ItemIdentifier
    let isFromOther: Bool
    let label: Size
  }

  /// A waiting shape that can land: its place in the waiting list, its neighbour's frame, and
  /// the connector that joins them.
  private struct Landing {
    let index: Int
    let anchor: Rect
    let join: Join
  }

  /// Lands each shape with no place. The earliest shape in the diagram's order with a connector
  /// to a shape that has a frame lands alone beside that neighbour, the one at the other end of
  /// its first such connector, when there is a clear spot there; else with its group, else it
  /// goes past the drawing. When no waiting shape has such a connector, the earliest one in a
  /// group that holds a shape with a frame lands with that group (`spotInGroup`); failing that,
  /// the earliest one goes past the drawing and the rest may then land beside it. A shape with no
  /// connector at all lands in one `LandingBlock` with every waiting shape like it in the same
  /// holder, the block going where the first would; a block with no clear spot by its group
  /// lands one shape at a time instead. A placed figure's card is kept clear of as a
  /// shape is. Frames that wrap their shapes are wrapped again after each landing.
  mutating func land(
    _ shapes: [DiagramShape],
    in diagram: Diagram,
    wrapping: [(shape: DiagramShape, depth: Int)],
    measurer: some TextMeasuring,
  ) {
    let joins = Self.joins(of: diagram.connectors, measurer: measurer)
    let nesting = ShapeNesting(diagram.shapes)
    let figureCards = DiagramScene.placedFigureCards(of: diagram)

    var waiting = shapes
    var alone: Set<ItemIdentifier> = []
    var edge: Point?
    while !waiting.isEmpty {
      let landing = nextLanding(in: waiting, joins: joins)
      let index = landing?.index ?? nextInGroup(waiting, in: diagram, nesting: nesting) ?? 0
      let shape = waiting[index]
      let members = landing == nil
        ? Self.block(led: shape, in: waiting, joins: joins, alone: alone)
        : [shape]
      let block = LandingBlock(sizes: members.map { member in
        ShapeMetrics.size(of: member, measurer: measurer)
      })
      let holders = nesting.holders(of: shape.id)
      let others = diagram.shapes.filter { other in
        !holders.contains(other.id)
      }.compactMap { other in
        frames[other.id]
      } + figureCards

      let beside = landing.flatMap { landing in
        Self.clearSpot(for: block.size, beside: landing, among: others, flow: diagram.direction)
      } ?? spotInGroup(
        for: shape,
        block: block,
        in: diagram,
        nesting: nesting,
        figureCards: figureCards,
      )
      if beside == nil, members.count > 1,
         nextInGroup([shape], in: diagram, nesting: nesting) != nil
      {
        alone.formUnion(members.map(\.id))
        continue
      }

      let landed = Set(members.map(\.id))
      waiting.removeAll { other in
        landed.contains(other.id)
      }
      let origin = beside ?? spotPast(
        size: block.size,
        among: others,
        edge: &edge,
        flow: diagram.direction,
      )
      place(members, in: block, at: origin)
      wrapFrames(wrapping, around: diagram.shapes)
    }
  }

  /// The shapes that land in one block with `shape`: when it has no connector, every waiting
  /// shape in the same holder with none either, in order, but for those that must land alone;
  /// else the shape by itself.
  private static func block(
    led shape: DiagramShape,
    in waiting: [DiagramShape],
    joins: [ItemIdentifier: [Join]],
    alone: Set<ItemIdentifier>,
  ) -> [DiagramShape] {
    let isLoose = { (other: DiagramShape) -> Bool in
      other.container == shape.container
        && joins[other.id, default: []].isEmpty
        && !alone.contains(other.id)
    }
    return isLoose(shape) ? waiting.filter(isLoose) : [shape]
  }

  /// Places each shape in its cell of the block, the block's top left corner at `origin`.
  private mutating func place(
    _ shapes: [DiagramShape],
    in block: LandingBlock,
    at origin: Point,
  ) {
    for (shape, cell) in zip(shapes, block.cells) {
      place(shape, in: Rect(
        origin: Point(x: origin.x + cell.minX, y: origin.y + cell.minY),
        size: cell.size,
      ))
    }
  }

  /// The first waiting shape, in order, with a connector to a shape that has a frame, and the
  /// first such connector; none when no waiting shape has one.
  private func nextLanding(
    in waiting: [DiagramShape],
    joins: [ItemIdentifier: [Join]],
  ) -> Landing? {
    for (index, shape) in waiting.enumerated() {
      for join in joins[shape.id, default: []] {
        if let anchor = frames[join.other] {
          return Landing(index: index, anchor: anchor, join: join)
        }
      }
    }
    return nil
  }

  /// The spot beside the neighbour that `RoomSearch` finds, starting from the spot the shape
  /// would like, when it covers no other shape and keeps the box gap to every one; none when
  /// it does not.
  private static func clearSpot(
    for size: Size,
    beside landing: Landing,
    among others: [Rect],
    flow: FlowDirection,
  ) -> Point? {
    let request = RoomRequest(
      size: size,
      anchor: landing.anchor,
      stack: 0,
      preference: RoomPreference(
        origin: likedSpot(for: size, landing: landing, flow: flow),
        clearance: Arrangement.boxGap,
      ),
    )
    guard let origin = RoomSearch(walls: others).origins(for: [request]).first else {
      return nil
    }

    let card = Rect(origin: origin, size: size)
    return others.allSatisfy { other in
      gap(between: card, and: other) >= Arrangement.boxGap - give
    } ? origin : nil
  }

  /// The next spot past the drawing: the first time, past everything that has a frame at the
  /// layer gap, under it for a diagram flowing right, left edges in line, and to its right for
  /// one flowing down, top edges in line; after that, on along the same edge. A spot nearer
  /// than the box gap to another shape is moved on along the edge past it.
  private func spotPast(
    size: Size,
    among others: [Rect],
    edge: inout Point?,
    flow: FlowDirection,
  ) -> Point {
    let isDown = flow == .down
    var spot = edge ?? Self.edgeStart(of: frames.values, isDown: isDown)
    while true {
      let card = Rect(origin: spot, size: size)
      let near = others.filter { other in
        Self.gap(between: card, and: other) < Arrangement.boxGap - Self.give
      }
      guard !near.isEmpty else {
        break
      }

      if isDown {
        spot.y = (near.map(\.maxY).max() ?? spot.y) + Arrangement.boxGap
      } else {
        spot.x = (near.map(\.maxX).max() ?? spot.x) + Arrangement.boxGap
      }
    }

    edge = isDown
      ? Point(x: spot.x, y: spot.y + size.height + Arrangement.boxGap)
      : Point(x: spot.x + size.width + Arrangement.boxGap, y: spot.y)
    return spot
  }

  /// Where the edge past the frames starts, the origin when there are none.
  private static func edgeStart(
    of frames: some Collection<Rect>,
    isDown: Bool,
  ) -> Point {
    let bounds = frames.reduce(nil as Rect?) { bounds, frame in
      bounds?.union(frame) ?? frame
    }
    let gap = Arrangement.layerGap
    return bounds.map { bounds in
      isDown
        ? Point(x: bounds.maxX + gap, y: bounds.minY)
        : Point(x: bounds.minX, y: bounds.maxY + gap)
    } ?? .zero
  }

  /// The spot a shape would like beside its neighbour: past it along the flow when the
  /// connector runs from the neighbour, before it otherwise, centred across the flow, at the
  /// gap an arrangement keeps between layers for the connector's label.
  private static func likedSpot(
    for size: Size,
    landing: Landing,
    flow: FlowDirection,
  ) -> Point {
    let anchor = landing.anchor
    let isAfter = landing.join.isFromOther
    let gap = Arrangement.layerGap(label: landing.join.label, flow: flow == .down ? .down : .right)
    switch flow {
    case .down:
      return Point(
        x: anchor.center.x - size.width / 2,
        y: isAfter ? anchor.maxY + gap : anchor.minY - gap - size.height,
      )
    case .right:
      return Point(
        x: isAfter ? anchor.maxX + gap : anchor.minX - gap - size.width,
        y: anchor.center.y - size.height / 2,
      )
    }
  }

  /// How far two rectangles may pass each other before it counts: room for rounding.
  static let give = 0.5

  /// The gap between two rectangles, the wider of across and down; below 0 when they overlap.
  static func gap(
    between first: Rect,
    and second: Rect,
  ) -> Double {
    max(
      max(first.minX - second.maxX, second.minX - first.maxX),
      max(first.minY - second.maxY, second.minY - first.maxY),
    )
  }

  /// Each shape's connectors in the diagram's order, as the shape at the other end with the
  /// room the label takes; a connector from a shape to itself is left out.
  private static func joins(
    of connectors: [DiagramConnector],
    measurer: some TextMeasuring,
  ) -> [ItemIdentifier: [Join]] {
    var joins: [ItemIdentifier: [Join]] = [:]
    for connector in connectors where connector.from != connector.to {
      let label = SceneConnector.labelSize(of: connector, measurer: measurer)
      joins[connector.to, default: []].append(
        Join(other: connector.from, isFromOther: true, label: label),
      )
      joins[connector.from, default: []].append(
        Join(other: connector.to, isFromOther: false, label: label),
      )
    }
    return joins
  }
}
