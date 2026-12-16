/// A rectangle made of an origin, its corner with the smallest coordinates, and a size.
public struct Rect: Equatable, Hashable, Sendable {
  /// The corner with the smallest x and y.
  public var origin: Point

  /// The width and height.
  public var size: Size

  /// The smallest x of the rectangle.
  public var minX: Double {
    origin.x
  }

  /// The smallest y of the rectangle.
  public var minY: Double {
    origin.y
  }

  /// The largest x of the rectangle.
  public var maxX: Double {
    origin.x + size.width
  }

  /// The largest y of the rectangle.
  public var maxY: Double {
    origin.y + size.height
  }

  /// The point halfway between the edges on each axis.
  public var center: Point {
    Point(
      x: origin.x + size.width / 2,
      y: origin.y + size.height / 2,
    )
  }

  /// Creates a rectangle from its origin and size.
  public init(
    origin: Point,
    size: Size,
  ) {
    self.origin = origin
    self.size = size
  }

  /// Creates a rectangle from the coordinates of its origin and its dimensions.
  public init(
    x: Double,
    y: Double,
    width: Double,
    height: Double,
  ) {
    self.init(
      origin: Point(x: x, y: y),
      size: Size(width: width, height: height),
    )
  }

  /// Whether the point lies inside the rectangle; a point on an edge or a corner counts as inside.
  ///
  /// A rectangle with a negative or undefined size contains nothing.
  public func contains(_ point: Point) -> Bool {
    point.x >= minX && point.x <= maxX && point.y >= minY && point.y <= maxY
  }

  /// Whether the two rectangles overlap; rectangles that only touch along an edge or at a
  /// corner do not. A zero-size rectangle overlaps another only when it lies strictly inside it.
  public func intersects(_ other: Rect) -> Bool {
    minX < other.maxX && other.minX < maxX && minY < other.maxY && other.minY < maxY
  }

  /// The smallest rectangle that holds both rectangles.
  public func union(_ other: Rect) -> Rect {
    let unionMinX = min(minX, other.minX)
    let unionMinY = min(minY, other.minY)

    return Rect(
      x: unionMinX,
      y: unionMinY,
      width: max(maxX, other.maxX) - unionMinX,
      height: max(maxY, other.maxY) - unionMinY,
    )
  }

  /// The rectangle moved in by the given amounts on each side; a negative amount grows it.
  ///
  /// A dimension that would fall below zero becomes zero, placed at the rectangle's centre.
  public func insetBy(
    horizontal: Double,
    vertical: Double,
  ) -> Rect {
    let width = max(size.width - 2 * horizontal, 0)
    let height = max(size.height - 2 * vertical, 0)

    return Rect(
      x: center.x - width / 2,
      y: center.y - height / 2,
      width: width,
      height: height,
    )
  }

  /// The rectangle moved by the given amounts, keeping its size.
  public func offsetBy(
    horizontal: Double,
    vertical: Double,
  ) -> Rect {
    Rect(
      origin: Point(
        x: origin.x + horizontal,
        y: origin.y + vertical,
      ),
      size: size,
    )
  }
}
