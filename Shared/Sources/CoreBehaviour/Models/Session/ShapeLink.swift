import CoreDiagram
import CoreGeometry

/// An arrow being drawn from the dot of the one selected shape: the shape, the dot's centre,
/// the pointer and the shape under it, and where every shape and note of the scene was at the
/// press.
struct ShapeLink: Equatable, Sendable {
  /// How far the dot's centre stands out from its side, in slops: 18 points on screen, the
  /// distance the painter draws it at.
  static let dotDistance = 6.0

  /// How near the dot's centre a press grabs it, in slops: 6 points on screen.
  static let reach = 2.0

  /// The shape the arrow starts at.
  let source: ItemIdentifier

  /// The dot's centre at the press, in the scene's units.
  let start: Point

  /// Every shape's frame origin and every note's card origin at the press.
  let origins: [ItemIdentifier: Point]

  /// The pointer, once it has moved.
  private(set) var pointer: Point?

  /// The shape the arrow would end at, if any.
  var target: ItemIdentifier?

  /// Whether the pointer was let go over a target.
  private(set) var isDropped = false

  /// What the window shows while the button is down: a line from the dot's centre to the
  /// pointer and the target; none until the pointer moves.
  var preview: SceneLink? {
    pointer.map { pointer in
      SceneLink(start: start, end: pointer, target: target)
    }
  }

  /// The pointer is now at the point, over the scene.
  mutating func move(
    to point: Point,
    on scene: DiagramScene,
  ) {
    pointer = point
    target = scene.linkTarget(at: point, from: source)
  }

  /// The pointer was let go at the point, over the scene.
  mutating func drop(
    at point: Point,
    on scene: DiagramScene,
  ) {
    move(to: point, on: scene)
    isDropped = target != nil
  }

  /// The batch that adds the arrow, made from the template with a readable new id, from the
  /// source to the target; and, so that nothing moves by itself, one move for every shape and
  /// note with no saved place, where it was at the press, not placed by a person. Empty until
  /// it is let go over a target, with no template, or when the diagram no longer has either
  /// end.
  func edits(
    on diagram: Diagram,
    template: DiagramConnector?,
  ) -> [DiagramEdit] {
    let shapes = Set(diagram.shapes.map(\.id))
    guard
      isDropped,
      let target,
      var connector = template,
      shapes.contains(source),
      shapes.contains(target)
    else {
      return []
    }

    connector.id = diagram.newConnectorIdentifier(from: source, to: target)
    connector.from = source
    connector.to = target
    return [.addConnector(connector)] + UnplacedPins.edits(on: diagram, origins: origins)
  }
}
