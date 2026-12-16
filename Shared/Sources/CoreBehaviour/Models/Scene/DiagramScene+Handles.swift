import CoreDiagram
import CoreGeometry

extension DiagramScene {
  /// The handles of the selection: one at each corner and side middle of the frame of the
  /// one shape selected, when the selection is only it and it can be resized; else none.
  func handles(for selection: Set<ItemIdentifier>) -> [SceneHandle] {
    guard
      selection.count == 1,
      let selected = selection.first,
      let shape = shapes.first(where: { $0.id == selected }),
      shape.isResizable
    else {
      return []
    }

    return HandleEdge.allCases.map { edge in
      SceneHandle(edge: edge, point: Self.point(of: edge, on: shape.frame))
    }
  }

  /// The handle nearest the point, within the reach of it, in the scene's units; none when no
  /// handle is that close.
  func handle(
    at point: Point,
    reach: Double,
  ) -> SceneHandle? {
    let distances = handles.map { handle in
      let across = handle.point.x - point.x
      let down = handle.point.y - point.y
      return (handle, across * across + down * down)
    }
    return distances
      .filter { $0.1 <= reach * reach }
      .min { $0.1 < $1.1 }?
      .0
  }

  /// Where the handle at the edge sits on the frame.
  private static func point(
    of edge: HandleEdge,
    on frame: Rect,
  ) -> Point {
    Point(
      x: frame.minX + (edge.across + 1) / 2 * frame.size.width,
      y: frame.minY + (edge.down + 1) / 2 * frame.size.height,
    )
  }
}
