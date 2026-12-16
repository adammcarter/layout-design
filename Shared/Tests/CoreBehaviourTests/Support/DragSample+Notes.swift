import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

extension DragSample {
  /// Boxes 100 by 40, `a` at the origin, `b` 300 to its right and `c` 200 below `a`, with
  /// `a--b` labelled "calls"; `note-1` on `a`, `note-2` on `a--b` and `note-3` on `b`. When
  /// placed, every box has a place a person gave it and `note-3` sits at (450, 120); else
  /// nothing has a place and the scene arranges the boxes and finds the notes room.
  static func noted(placed: Bool = true) throws -> Diagram {
    let size = Size(width: 100, height: 40)
    return try Diagram(
      title: "Noted",
      direction: .down,
      shapes: [
        Sample.shape("a", at: placed ? Point(x: 0, y: 0) : nil, size: size),
        Sample.shape("b", at: placed ? Point(x: 300, y: 0) : nil, size: size),
        Sample.shape("c", at: placed ? Point(x: 0, y: 200) : nil, size: size),
      ],
      connectors: [Sample.connector("a--b", from: "a", to: "b", label: "calls")],
      notes: [
        Sample.note("note-1", pinnedTo: "a"),
        Sample.note("note-2", pinnedTo: "a--b"),
        Sample.note("note-3", pinnedTo: "b", at: placed ? Point(x: 450, y: 120) : nil),
      ],
    )
  }

  /// The named note in the scene.
  static func note(
    _ name: String,
    in scene: DiagramScene,
  ) throws -> SceneNote {
    try #require(scene.notes.first { $0.id.rawValue == name })
  }

  /// The named note's card in the scene.
  static func card(
    of name: String,
    in scene: DiagramScene,
  ) throws -> Rect {
    try note(name, in: scene).frame
  }

  /// Whether the point lies on the rectangle's edge, give or take half a point.
  static func isOnEdge(
    _ point: Point,
    of rect: Rect,
  ) -> Bool {
    let give = 0.5
    let isWithin = point.x >= rect.minX - give && point.x <= rect.maxX + give
      && point.y >= rect.minY - give && point.y <= rect.maxY + give
    let isOnSide = abs(point.x - rect.minX) <= give || abs(point.x - rect.maxX) <= give
      || abs(point.y - rect.minY) <= give || abs(point.y - rect.maxY) <= give
    return isWithin && isOnSide
  }
}
