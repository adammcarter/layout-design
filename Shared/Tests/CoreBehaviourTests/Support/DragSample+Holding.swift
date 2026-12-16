import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

extension DragSample {
  /// Every note's card in the scene, by name.
  static func cards(in scene: DiagramScene) -> [String: Rect] {
    var cards: [String: Rect] = [:]
    for note in scene.notes {
      cards[note.id.rawValue] = note.frame
    }
    return cards
  }

  /// The middle of the named note's card, or of the named shape's frame, in the scene.
  static func spot(
    of name: String,
    in scene: DiagramScene,
  ) throws -> Point {
    if scene.notes.contains(where: { $0.id.rawValue == name }) {
      return try card(of: name, in: scene).center
    }
    return try middle(of: name, in: scene)
  }

  /// The pointer's steps from the start over the middle of each named note or shape in turn,
  /// with a step halfway to each, and one more 60 across and 50 down past the last.
  static func steps(
    from start: Point,
    over names: [String],
    in scene: DiagramScene,
  ) throws -> [Point] {
    var steps: [Point] = []
    var last = start
    for name in names {
      let next = try spot(of: name, in: scene)
      steps.append(Point(x: (last.x + next.x) / 2, y: (last.y + next.y) / 2))
      steps.append(next)
      last = next
    }
    steps.append(point(last, movedBy: 60, 50))
    return steps
  }

  /// The places the edits give the named item, in order.
  static func places(
    of name: String,
    in edits: [DiagramEdit],
  ) -> [DiagramPosition?] {
    edits.compactMap { edit in
      guard case let .move(identifier, position) = edit, identifier.rawValue == name else {
        return nil
      }

      return .some(position)
    }
  }

  /// The moves among the edits that a person placed: what the drag itself takes, and the
  /// notes with such a place that travel with it.
  static func byPerson(_ edits: [DiagramEdit]) -> [DiagramEdit] {
    edits.filter { edit in
      guard case let .move(_, position) = edit else {
        return true
      }

      return position?.isPlacedByPerson ?? true
    }
  }

  /// The one place the edits give the named item.
  static func place(
    of name: String,
    in edits: [DiagramEdit],
  ) throws -> DiagramPosition {
    let places = places(of: name, in: edits)
    let only = try #require(
      places.count == 1 ? places.first : nil,
      "\(name) moved \(places.count) times",
    )
    return try #require(only)
  }

  /// A session that clicked each point in turn, the first alone and the rest with Shift, then
  /// pressed the start, over the diagram's scene, and has not moved yet.
  static func pressed(
    at start: Point,
    clicking points: [Point] = [],
    of diagram: Diagram,
  ) -> CanvasSession {
    let scene = scene(of: diagram)
    var session = CanvasSession()
    for (index, point) in points.enumerated() {
      session.click(at: point, extending: index > 0, on: scene, of: diagram)
    }
    session.handle(
      .pressed(point: start, slop: CanvasSession.slop, extending: false),
      on: scene,
      of: diagram,
    )
    return session
  }
}
