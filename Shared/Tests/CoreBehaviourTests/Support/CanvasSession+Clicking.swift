import CoreBehaviour
import CoreDiagram
import CoreGeometry

extension CanvasSession {
  /// The slop a click is given: 3 points on screen at actual size.
  static let slop = 3.0

  /// A press and a release at the same point, over a scene whose stored diagram is the given
  /// one, or one with no shapes.
  mutating func click(
    at point: Point,
    extending: Bool = false,
    on scene: DiagramScene,
    of diagram: Diagram = Diagram(title: "Plain", direction: .down),
  ) {
    handle(
      .pressed(point: point, slop: Self.slop, extending: extending),
      on: scene,
      of: diagram,
    )
    handle(.released(point: point), on: scene, of: diagram)
  }
}
