import CoreGeometry
import CoreLayout

/// Sample rectangles and checks on routes, made only through public interfaces.
enum RouteSample {
  /// The rectangle every sample route starts at.
  static let home = Rect(x: 0, y: 0, width: 100, height: 40)

  /// Rectangles apart from `home`: beside it, under it, off each corner, and two whose
  /// sides only partly face it.
  static let apart: [Rect] = [
    Rect(x: 200, y: 0, width: 100, height: 40),
    Rect(x: 200, y: 100, width: 100, height: 40),
    Rect(x: 200, y: -100, width: 100, height: 40),
    Rect(x: -300, y: 60, width: 100, height: 40),
    Rect(x: 0, y: 100, width: 100, height: 40),
    Rect(x: 200, y: 300, width: 100, height: 40),
    Rect(x: -200, y: 300, width: 100, height: 40),
    Rect(x: 30, y: -200, width: 160, height: 40),
    Rect(x: 300, y: 100, width: 100, height: 40),
    Rect(x: 200, y: 140, width: 100, height: 40),
    Rect(x: 200, y: 24, width: 100, height: 40),
    Rect(x: 76, y: 100, width: 100, height: 40),
  ]

  static let lanes: [RouteLane] = [
    .only,
    RouteLane(index: 0, count: 2),
    RouteLane(index: 1, count: 2),
    RouteLane(index: 2, count: 3),
  ]

  /// The stretches of a route, each as its two ends.
  static func stretches(of route: Route) -> [(from: Point, to: Point)] {
    zip(route.points, route.points.dropFirst()).map { start, end in
      (from: start, to: end)
    }
  }

  /// Whether the point lies on the rectangle's border.
  static func isOnBorder(
    _ point: Point,
    of rect: Rect,
  ) -> Bool {
    let isOnSide = point.x == rect.minX || point.x == rect.maxX
    let isOnTopOrBottom = point.y == rect.minY || point.y == rect.maxY

    return rect.contains(point) && (isOnSide || isOnTopOrBottom)
  }

  /// Whether two right-angle stretches share more than a touching end: they cross, or they
  /// run along each other.
  static func overlap(
    _ first: (from: Point, to: Point),
    _ second: (from: Point, to: Point),
  ) -> Bool {
    let firstBox = box(of: first)
    let secondBox = box(of: second)
    let sharedWidth = min(firstBox.maxX, secondBox.maxX) - max(firstBox.minX, secondBox.minX)
    let sharedHeight = min(firstBox.maxY, secondBox.maxY) - max(firstBox.minY, secondBox.minY)
    guard sharedWidth >= 0, sharedHeight >= 0 else {
      return false
    }

    let isFirstFlat = first.from.y == first.to.y
    let isSecondFlat = second.from.y == second.to.y
    if isFirstFlat == isSecondFlat {
      return isFirstFlat ? sharedWidth > 0 : sharedHeight > 0
    }

    let flat = isFirstFlat ? firstBox : secondBox
    let upright = isFirstFlat ? secondBox : firstBox
    return upright.minX > flat.minX && upright.minX < flat.maxX
      && flat.minY > upright.minY && flat.minY < upright.maxY
  }

  private static func box(of stretch: (from: Point, to: Point)) -> Rect {
    Rect(origin: stretch.from, size: .zero).union(Rect(origin: stretch.to, size: .zero))
  }
}
