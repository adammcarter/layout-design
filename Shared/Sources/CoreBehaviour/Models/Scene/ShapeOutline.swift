import CoreDiagram
import CoreGeometry

/// A shape's frame and form: as much as a line that ends on the shape needs to know.
struct ShapeOutline {
  let form: ShapeForm
  let frame: Rect

  /// Where a line that reaches the frame at the point meets the shape's outline: the point
  /// itself for a form drawn to its frame, else further along the line's own stretch.
  func outlinePoint(
    for point: Point,
    runningTo next: Point,
  ) -> Point {
    let halfWidth = frame.size.width / 2
    let halfHeight = frame.size.height / 2
    guard form == .ellipse || form == .diamond, halfWidth > 0, halfHeight > 0 else {
      return point
    }

    let center = frame.center
    if point.y == next.y, point.x != next.x {
      let reach = halfWidth * reach(at: (point.y - center.y) / halfHeight)
      return Point(x: point.x < center.x ? center.x - reach : center.x + reach, y: point.y)
    }
    if point.x == next.x, point.y != next.y {
      let reach = halfHeight * reach(at: (point.x - center.x) / halfWidth)
      return Point(x: point.x, y: point.y < center.y ? center.y - reach : center.y + reach)
    }
    return point
  }

  /// Whether the point lies inside the shape: anywhere in the frame for a form drawn to it,
  /// else inside the ellipse or the diamond, its outline included.
  func contains(_ point: Point) -> Bool {
    guard frame.contains(point) else {
      return false
    }
    guard form == .ellipse || form == .diamond else {
      return true
    }

    let center = frame.center
    let halfWidth = frame.size.width / 2
    let halfHeight = frame.size.height / 2
    return abs(point.x - center.x) <= halfWidth * reach(at: (point.y - center.y) / halfHeight)
  }

  /// How far the outline reaches from the centre, as a share of the half size, at a place
  /// to the side given as a share of the other half size.
  private func reach(at share: Double) -> Double {
    let share = min(abs(share), 1)
    return form == .ellipse ? (1 - share * share).squareRoot() : 1 - share
  }
}
