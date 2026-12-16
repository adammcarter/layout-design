import CoreBehaviour
import CoreDiagram
import CoreGeometry

extension CanvasSession {
  /// A click on the named shape's middle, then a press on its dot's centre and a move to each
  /// point in turn, over the diagram's own scene; where the press was.
  @discardableResult
  mutating func link(
    from name: String,
    through points: [Point],
    slop: Double = slop,
    of diagram: Diagram,
  ) throws -> Point {
    let scene = DragSample.scene(of: diagram)
    try click(at: DragSample.middle(of: name, in: scene), on: scene, of: diagram)
    let start = try LinkSample.dotCentre(in: scene.selecting(selection), slop: slop)
    handle(.pressed(point: start, slop: slop, extending: false), on: scene, of: diagram)
    for point in points {
      handle(.moved(to: point), on: scene, of: diagram)
    }
    return start
  }

  /// The link above, moved to the point and let go there.
  mutating func dropLink(
    from name: String,
    at point: Point,
    of diagram: Diagram,
  ) throws {
    try link(from: name, through: [point], of: diagram)
    handle(.released(point: point), on: DragSample.scene(of: diagram), of: diagram)
  }
}
