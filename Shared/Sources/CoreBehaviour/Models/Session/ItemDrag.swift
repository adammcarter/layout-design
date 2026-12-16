import CoreDiagram
import CoreGeometry

/// A drag that began with a press on a shape or a note: where it began, how far it has gone,
/// and where every shape and note of the scene was at the press.
struct ItemDrag: Equatable, Sendable {
  /// The shape or note the press landed on.
  let pressed: ItemIdentifier

  /// The shapes and notes the person drags: the pressed one, or the selection it belongs to.
  /// A frame among them takes every shape it holds along; a connector among them moves
  /// nothing, since it follows its shapes. The notes on what moves travel with it.
  let dragged: Set<ItemIdentifier>

  /// Where the press began, in the scene's units.
  let start: Point

  /// How far the pointer may wander before the dragged items start to follow it.
  let slop: Double

  /// Every shape's frame origin and every note's card origin at the press.
  let origins: [ItemIdentifier: Point]

  /// What the dragged shapes click into line with.
  let snap: DragSnap

  /// How far the dragged items have gone from where they were at the press: the pointer's
  /// travel, clicked into line once past the slop.
  private(set) var travel = Point.zero

  /// The guides of the lines the dragged shapes are clicked into, once past the slop.
  private(set) var guides: [SceneGuide] = []

  /// Whether the pointer has once gone further than the slop.
  private(set) var isMoving = false

  /// The pointer is now at the point. Whether it has gone past the slop is judged by its own
  /// travel; past it, the travel is clicked into line afresh from that, within twice the
  /// slop.
  mutating func move(to point: Point) {
    let pointer = Point(x: point.x - start.x, y: point.y - start.y)
    if !isMoving {
      isMoving = pointer.x * pointer.x + pointer.y * pointer.y > slop * slop
    }
    guard isMoving else {
      travel = pointer
      guides = []
      return
    }

    (travel, guides) = snap.snapped(pointer, reach: 2 * slop)
  }

  /// The batch that puts the dragged shapes and notes where the drag has taken them, placed
  /// by the person, and pins everything else, so that nothing moves by itself: one move per
  /// shape in the diagram's order, then one per note. Every other shape and every note with
  /// no saved place is held where it was at the press, not placed by a person. A note on an
  /// item the drag moves travels with it by the same travel and keeps whether a person placed
  /// it. An item the diagram no longer has, or one that was not there at the press, is left
  /// out (`ItemMoves`, every dragged item moved by the one travel).
  func edits(on diagram: Diagram) -> [DiagramEdit] {
    guard isMoving, travel != .zero else {
      return []
    }

    let offsets = Dictionary(
      dragged.map { item in
        (item, travel)
      },
      uniquingKeysWith: { first, _ in first },
    )
    return ItemMoves(offsets: offsets, origins: origins).edits(on: diagram)
  }
}
