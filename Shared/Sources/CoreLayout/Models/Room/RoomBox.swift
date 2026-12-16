import CoreGeometry

/// A rectangle's edges as plain numbers, for checks made many times over.
struct RoomBox: Sendable {
  let minX: Double
  let minY: Double
  let maxX: Double
  let maxY: Double

  /// Whether the rectangle is wider and taller than nothing.
  let hasArea: Bool

  init(_ rect: Rect) {
    minX = rect.minX
    minY = rect.minY
    maxX = rect.maxX
    maxY = rect.maxY
    hasArea = rect.size.width > 0 && rect.size.height > 0
  }

  init(
    minX: Double,
    minY: Double,
    maxX: Double,
    maxY: Double,
    hasArea: Bool,
  ) {
    self.minX = minX
    self.minY = minY
    self.maxX = maxX
    self.maxY = maxY
    self.hasArea = hasArea
  }

  init(
    from first: Point,
    to second: Point,
  ) {
    minX = min(first.x, second.x)
    minY = min(first.y, second.y)
    maxX = max(first.x, second.x)
    maxY = max(first.y, second.y)
    hasArea = maxX > minX && maxY > minY
  }

  /// The rectangle with the give taken off every side.
  static func inside(of rect: Rect) -> RoomBox {
    RoomBox(rect.insetBy(horizontal: RoomMetrics.give, vertical: RoomMetrics.give))
  }
}
