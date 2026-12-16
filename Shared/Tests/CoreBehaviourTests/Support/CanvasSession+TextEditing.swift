import CoreBehaviour
import CoreDiagram
import CoreGeometry

extension CanvasSession {
  /// The first click's press and release at the point, then the second click's double-click,
  /// over the diagram's own scene.
  mutating func doubleClick(
    at point: Point,
    of diagram: Diagram,
  ) {
    let scene = DragSample.scene(of: diagram)
    click(at: point, on: scene, of: diagram)
    handle(.doubleClicked(point: point, slop: Self.slop), on: scene, of: diagram)
  }

  /// A double-click on the middle of the named item: a shape, a note's card or a label.
  mutating func doubleClick(
    _ name: String,
    of diagram: Diagram,
  ) throws {
    try doubleClick(at: TextSample.middle(of: name, in: DragSample.scene(of: diagram)), of: diagram)
  }
}
