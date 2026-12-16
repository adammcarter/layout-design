import CoreBehaviour
import CoreGeometry

extension NoteRoomCheck {
  /// How near a thing may come to a card before it crowds it.
  static let breathingRoom = 8.0

  /// What comes nearer than 8 to the card without lying under it: every box, label, badge
  /// and title, every card of the notes given, every connector's line, the pins of the notes
  /// given and the outline of every frame that holds shapes; only the item itself aside, so
  /// a line or pin that touches the item crowds the card like any other.
  static func crowding(
    of card: Rect,
    item: Rect,
    others: [SceneNote],
    in scene: DiagramScene,
  ) -> Int {
    let reach = breathingRoom - give
    let near = card.insetBy(horizontal: -reach, vertical: -reach)
    let walls = boxes(in: scene) + labels(in: scene) + badges(in: scene) + titles(in: scene)
      + others.map(\.frame)
    let blocks = walls.filter { $0 != item }.count { wall in
      near.intersects(wall) && !covers(card, wall)
    }

    let grown = card.insetBy(horizontal: -breathingRoom, vertical: -breathingRoom)
    let pins = others.compactMap(\.pin).map { pin in
      [pin.start, pin.end]
    }
    let lines = scene.connectors.map(\.points) + pins
    let outlines = holders(in: scene).filter { $0 != item }.map(outline(of:))
    let strokes = (lines + outlines).count { line in
      liesOver(grown, line: line) && !liesOver(card, line: line)
    }

    return blocks + strokes
  }

  /// What comes nearer than 8 to the note's card without lying under it, every other note's
  /// card and pin included.
  static func crowding(
    of note: SceneNote,
    item: Rect,
    in scene: DiagramScene,
  ) -> Int {
    let others = scene.notes.filter { $0.id != note.id }
    return crowding(of: note.frame, item: item, others: others, in: scene)
  }

  /// Every frame that holds another shape.
  static func holders(in scene: DiagramScene) -> [Rect] {
    let frames = scene.shapes.map(\.frame)
    let boxes = boxes(in: scene)
    return frames.filter { frame in
      !boxes.contains(frame)
    }
  }

  /// The four sides of a rectangle, corner to corner.
  private static func outline(of frame: Rect) -> [Point] {
    [
      Point(x: frame.minX, y: frame.minY),
      Point(x: frame.maxX, y: frame.minY),
      Point(x: frame.maxX, y: frame.maxY),
      Point(x: frame.minX, y: frame.maxY),
      Point(x: frame.minX, y: frame.minY),
    ]
  }
}
