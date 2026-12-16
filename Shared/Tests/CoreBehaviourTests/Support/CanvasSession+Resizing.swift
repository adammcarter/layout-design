import CoreBehaviour
import CoreDiagram
import CoreGeometry

extension CanvasSession {
  /// A click that selects the named shape (at `selectingAt`, or its middle), then a press on
  /// its handle at the edge and a move by the travel, over the diagram's own scene.
  mutating func resize(
    _ name: String,
    from edge: HandleEdge,
    by travel: Point,
    slop: Double = slop,
    selectingAt: Point? = nil,
    of diagram: Diagram,
  ) throws {
    let scene = DragSample.scene(of: diagram)
    let frame = try DragSample.frame(of: name, in: scene)
    click(at: selectingAt ?? frame.center, on: scene, of: diagram)
    let start = ResizeSample.point(of: edge, on: frame)
    handle(.pressed(point: start, slop: slop, extending: false), on: scene, of: diagram)
    handle(.moved(to: DragSample.point(start, movedBy: travel.x, travel.y)), on: scene, of: diagram)
  }

  /// The resize above, let go where it ended.
  mutating func dropResize(
    _ name: String,
    from edge: HandleEdge,
    by travel: Point,
    selectingAt: Point? = nil,
    of diagram: Diagram,
  ) throws {
    try resize(name, from: edge, by: travel, selectingAt: selectingAt, of: diagram)
    let scene = DragSample.scene(of: diagram)
    let start = try ResizeSample.point(of: edge, on: DragSample.frame(of: name, in: scene))
    handle(
      .released(point: DragSample.point(start, movedBy: travel.x, travel.y)),
      on: scene,
      of: diagram,
    )
  }
}
