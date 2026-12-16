import CoreGeometry
import Testing

struct RectTests {
  private static let square = Rect(
    x: 0,
    y: 0,
    width: 10,
    height: 10,
  )

  @Test
  func `convenience init sets origin and size`() {
    let rect = Rect(
      x: 1,
      y: 2,
      width: 3,
      height: 4,
    )

    #expect(
      rect == Rect(
        origin: Point(x: 1, y: 2),
        size: Size(width: 3, height: 4),
      ),
    )
  }

  @Test
  func `edges and centre come from origin and size`() {
    let rect = Rect(
      x: 1,
      y: 2,
      width: 4,
      height: 6,
    )

    #expect(rect.minX == 1)
    #expect(rect.minY == 2)
    #expect(rect.maxX == 5)
    #expect(rect.maxY == 8)
    #expect(rect.center == Point(x: 3, y: 5))
  }

  @Test
  func `a zero size has every edge and the centre at its origin`() {
    let rect = Rect(
      origin: Point(x: 7, y: -3),
      size: .zero,
    )

    #expect(rect.minX == 7)
    #expect(rect.maxX == 7)
    #expect(rect.minY == -3)
    #expect(rect.maxY == -3)
    #expect(rect.center == Point(x: 7, y: -3))
  }

  @Test(
    arguments: [
      (Point(x: 5, y: 5), true),
      (Point(x: 0, y: 5), true),
      (Point(x: 10, y: 5), true),
      (Point(x: 5, y: 0), true),
      (Point(x: 5, y: 10), true),
      (Point(x: 0, y: 0), true),
      (Point(x: 10, y: 10), true),
      (Point(x: -0.001, y: 5), false),
      (Point(x: 10.001, y: 5), false),
      (Point(x: 5, y: 10.001), false),
      (Point(x: 11, y: 11), false),
    ],
  )
  func `contains counts edges and corners as inside`(
    point: Point,
    isInside: Bool,
  ) {
    #expect(Self.square.contains(point) == isInside)
  }

  @Test(
    arguments: [
      (Point(x: 4, y: 4), true),
      (Point(x: 4, y: 4.001), false),
    ],
  )
  func `a zero-size rectangle contains only its origin`(
    point: Point,
    isInside: Bool,
  ) {
    let rect = Rect(
      origin: Point(x: 4, y: 4),
      size: .zero,
    )

    #expect(rect.contains(point) == isInside)
  }

  @Test(
    arguments: [
      Rect(x: 0, y: 0, width: -10, height: 10),
      Rect(x: 0, y: 0, width: 10, height: -10),
      Rect(x: 0, y: 0, width: .nan, height: 10),
      Rect(x: .nan, y: 0, width: 10, height: 10),
    ],
  )
  func `contains is false for a negative or undefined size`(rect: Rect) {
    #expect(!rect.contains(Point(x: 0, y: 0)))
  }

  @Test(
    arguments: [
      (Rect(x: 5, y: 5, width: 10, height: 10), true),
      (Rect(x: 2, y: 2, width: 3, height: 3), true),
      (Rect(x: -5, y: -5, width: 20, height: 20), true),
      (Rect(x: 0, y: 0, width: 10, height: 10), true),
      (Rect(x: 10, y: 0, width: 5, height: 10), false),
      (Rect(x: 0, y: 10, width: 10, height: 5), false),
      (Rect(x: -5, y: 0, width: 5, height: 10), false),
      (Rect(x: 10, y: 10, width: 5, height: 5), false),
      (Rect(x: 20, y: 20, width: 5, height: 5), false),
      (Rect(x: 0, y: 11, width: 10, height: 5), false),
    ],
  )
  func `intersects needs shared area so touching edges do not count`(
    other: Rect,
    isIntersecting: Bool,
  ) {
    #expect(Self.square.intersects(other) == isIntersecting)
    #expect(other.intersects(Self.square) == isIntersecting)
  }

  @Test(
    arguments: [
      (Rect(x: 5, y: 5, width: 0, height: 0), true),
      (Rect(x: 0, y: 5, width: 0, height: 0), false),
      (Rect(x: 10, y: 10, width: 0, height: 0), false),
      (Rect(x: 20, y: 20, width: 0, height: 0), false),
    ],
  )
  func `a zero-size rectangle intersects only strictly inside`(
    other: Rect,
    isIntersecting: Bool,
  ) {
    #expect(Self.square.intersects(other) == isIntersecting)
  }

  @Test(
    arguments: [
      (
        Rect(x: 20, y: 30, width: 5, height: 5),
        Rect(x: 0, y: 0, width: 25, height: 35),
      ),
      (
        Rect(x: 2, y: 2, width: 3, height: 3),
        Rect(x: 0, y: 0, width: 10, height: 10),
      ),
      (
        Rect(x: -5, y: 5, width: 10, height: 10),
        Rect(x: -5, y: 0, width: 15, height: 15),
      ),
      (
        Rect(x: 10, y: 0, width: 5, height: 10),
        Rect(x: 0, y: 0, width: 15, height: 10),
      ),
      (
        Rect(x: 12, y: -4, width: 0, height: 0),
        Rect(x: 0, y: -4, width: 12, height: 14),
      ),
    ],
  )
  func `union is the smallest rectangle holding both`(
    other: Rect,
    expected: Rect,
  ) {
    #expect(Self.square.union(other) == expected)
    #expect(other.union(Self.square) == expected)
  }

  @Test(
    arguments: [
      (2.0, 3.0, Rect(x: 2, y: 3, width: 6, height: 4)),
      (0.0, 0.0, Rect(x: 0, y: 0, width: 10, height: 10)),
      (-2.0, -1.0, Rect(x: -2, y: -1, width: 14, height: 12)),
      (5.0, 5.0, Rect(x: 5, y: 5, width: 0, height: 0)),
      (6.0, 1.0, Rect(x: 5, y: 1, width: 0, height: 8)),
      (1.0, 8.0, Rect(x: 1, y: 5, width: 8, height: 0)),
      (100.0, 100.0, Rect(x: 5, y: 5, width: 0, height: 0)),
    ],
  )
  func `insetBy shrinks each side and clamps at zero about the centre`(
    horizontal: Double,
    vertical: Double,
    expected: Rect,
  ) {
    let inset = Self.square.insetBy(
      horizontal: horizontal,
      vertical: vertical,
    )

    #expect(inset == expected)
  }

  @Test(
    arguments: [
      (3.0, -4.0, Rect(x: 3, y: -4, width: 10, height: 10)),
      (0.0, 0.0, Rect(x: 0, y: 0, width: 10, height: 10)),
      (-10.0, 10.0, Rect(x: -10, y: 10, width: 10, height: 10)),
    ],
  )
  func `offsetBy moves the origin and keeps the size`(
    horizontal: Double,
    vertical: Double,
    expected: Rect,
  ) {
    let moved = Self.square.offsetBy(
      horizontal: horizontal,
      vertical: vertical,
    )

    #expect(moved == expected)
  }

  @Test
  func `equal rectangles hash alike`() {
    let rects: Set = [
      Rect(x: 1, y: 2, width: 3, height: 4),
      Rect(x: 1, y: 2, width: 3, height: 4),
    ]

    #expect(rects.count == 1)
  }
}
