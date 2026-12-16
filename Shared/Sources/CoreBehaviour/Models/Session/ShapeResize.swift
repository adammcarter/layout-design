import CoreDiagram
import CoreGeometry

/// A drag that began with a press on a resize handle of the one selected shape: the shape's
/// frame at the press, the handle, how far the pointer has gone, and where every shape and
/// note of the scene was at the press.
struct ShapeResize: Equatable, Sendable {
  /// The shape being resized.
  let shape: ItemIdentifier

  /// The handle the press landed on.
  let edge: HandleEdge

  /// The shape's frame at the press.
  let frame: Rect

  /// Where the press began, in the scene's units.
  let start: Point

  /// How far the pointer may wander before the shape starts to change.
  let slop: Double

  /// Every shape's frame origin and every note's card origin at the press.
  let origins: [ItemIdentifier: Point]

  /// How far the pointer is from where the press began.
  private(set) var travel = Point.zero

  /// Whether the pointer has once gone further than the slop.
  private(set) var isMoving = false

  /// The pointer is now at the point.
  mutating func move(to point: Point) {
    travel = Point(x: point.x - start.x, y: point.y - start.y)
    if !isMoving {
      isMoving = travel.x * travel.x + travel.y * travel.y > slop * slop
    }
  }

  /// The shape's frame now: the handle's sides moved by the travel, the opposite ones where
  /// they were, each side kept within the diagram's smallest and largest.
  var resized: Rect {
    let across = Self.span(
      from: frame.minX,
      length: frame.size.width,
      by: travel.x,
      side: edge.across,
    )
    let down = Self.span(from: frame.minY, length: frame.size.height, by: travel.y, side: edge.down)
    return Rect(x: across.start, y: down.start, width: across.length, height: down.length)
  }

  /// The batch that gives the shape its new size, and its new place when that changed or it
  /// had none, placed by the person when it moved; and, so that nothing moves by itself, one
  /// move for every other shape and note with no saved place, where it was at the press, not
  /// placed by a person. Empty until the pointer has gone further than the slop, when the
  /// frame is what it was at the press, or when the diagram no longer has the shape.
  func edits(on diagram: Diagram) -> [DiagramEdit] {
    let target = resized
    guard isMoving, target != frame, diagram.shapes.contains(where: { $0.id == shape }) else {
      return []
    }

    let nesting = ShapeNesting(diagram.shapes)
    let shapeEdits = diagram.shapes.flatMap { item -> [DiagramEdit] in
      guard item.id != shape else {
        return ownEdits(of: item, to: target)
      }
      guard !nesting.isWrapping(item), item.position == nil, let origin = origins[item.id] else {
        return []
      }

      return [.move(item.id, to: DiagramPosition(point: origin, isPlacedByPerson: false))]
    }
    let noteEdits = diagram.notes.compactMap { note -> DiagramEdit? in
      guard note.position == nil, let origin = origins[note.id] else {
        return nil
      }

      return .move(note.id, to: DiagramPosition(point: origin, isPlacedByPerson: false))
    }
    return shapeEdits + noteEdits
  }

  /// The resize of the shape itself, and its move when its place changed or it had none.
  private func ownEdits(
    of item: DiagramShape,
    to target: Rect,
  ) -> [DiagramEdit] {
    let resize = DiagramEdit.resize(shape, to: target.size)
    if target.origin != frame.origin {
      return [
        resize,
        .move(shape, to: DiagramPosition(point: target.origin, isPlacedByPerson: true)),
      ]
    }
    if item.position == nil {
      return [
        resize,
        .move(shape, to: DiagramPosition(point: target.origin, isPlacedByPerson: false)),
      ]
    }
    return [resize]
  }

  /// One side of the frame along one axis: `side` is -1 when the handle moves its start, 1
  /// when it moves its end, and 0 when it moves neither. The length is kept within the
  /// diagram's limits, and the side the handle does not move stays.
  private static func span(
    from start: Double,
    length: Double,
    by travel: Double,
    side: Double,
  ) -> (start: Double, length: Double) {
    let wanted = length + side * travel
    let kept = min(max(wanted, Diagram.minimumShapeSide), Diagram.maximumShapeSide)
    return side < 0 ? (start + length - kept, kept) : (start, kept)
  }
}
