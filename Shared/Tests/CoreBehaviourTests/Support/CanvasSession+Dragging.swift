import CoreBehaviour
import CoreDiagram
import CoreGeometry

extension CanvasSession {
  /// A press at the start, then a move to each point in turn, over the diagram's own scene.
  mutating func drag(
    from start: Point,
    through points: [Point],
    slop: Double = slop,
    extending: Bool = false,
    of diagram: Diagram,
  ) {
    let scene = DragSample.scene(of: diagram)
    handle(.pressed(point: start, slop: slop, extending: extending), on: scene, of: diagram)
    for point in points {
      handle(.moved(to: point), on: scene, of: diagram)
    }
  }

  /// The drag above, let go at its last point.
  mutating func drop(
    from start: Point,
    through points: [Point],
    of diagram: Diagram,
  ) {
    drag(from: start, through: points, of: diagram)
    handle(.released(point: points.last ?? start), on: DragSample.scene(of: diagram), of: diagram)
  }
}
