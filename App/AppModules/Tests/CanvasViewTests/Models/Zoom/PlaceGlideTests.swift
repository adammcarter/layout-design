import CoreGraphics
import Testing
@testable import CanvasView

struct PlaceGlideTests {
  private static func isClose(
    _ value: CGFloat,
    _ expected: CGFloat,
  ) -> Bool {
    abs(value - expected) < 0.0001
  }

  @Test(
    arguments: [
      (CGPoint(x: 0, y: 0), CGPoint(x: 340, y: 0)),
      (CGPoint(x: 120, y: -40), CGPoint(x: -500, y: 260)),
      (CGPoint(x: 9000, y: 7000), CGPoint(x: 9000, y: 6000)),
    ] as [(CGPoint, CGPoint)],
  )
  func `a move at one zoom starts at one place and ends exactly at the other`(
    start: CGPoint,
    end: CGPoint,
  ) throws {
    let glide = try #require(PlaceGlide(at: 1, showingFrom: start, to: end))

    #expect(glide.origin(at: 0) == start)
    #expect(glide.origin(at: 1) == end)
  }

  @Test(arguments: [0.1, 0.25, 0.5, 0.9] as [CGFloat])
  func `part of the way along, a move is that part of the straight line between`(
    progress: CGFloat,
  ) throws {
    let start = CGPoint(x: 120, y: -40)
    let end = CGPoint(x: -500, y: 260)
    let glide = try #require(PlaceGlide(at: 2, showingFrom: start, to: end))

    let shown = glide.origin(at: progress)

    #expect(Self.isClose(shown.x, start.x + (end.x - start.x) * progress))
    #expect(Self.isClose(shown.y, start.y + (end.y - start.y) * progress))
  }

  @Test(arguments: [0.25, 1, 3.5] as [CGFloat])
  func `a move keeps its one zoom all the way`(zoom: CGFloat) throws {
    let glide = try #require(PlaceGlide(
      at: zoom,
      showingFrom: .zero,
      to: CGPoint(x: 400, y: 300),
    ))

    #expect(glide.zoom == zoom)
  }

  /// Half a point on screen is the least move that shows: at 200%, a quarter of the drawing's
  /// units.
  @Test(
    arguments: [
      CGPoint(x: 100, y: 100),
      CGPoint(x: 100.2, y: 99.8),
      CGPoint(x: 99.76, y: 100),
    ],
  )
  func `there is no move between places that are as good as the same`(end: CGPoint) {
    #expect(PlaceGlide(at: 2, showingFrom: CGPoint(x: 100, y: 100), to: end) == nil)
  }

  @Test
  func `a move of half a point on screen is a move`() {
    #expect(PlaceGlide(at: 2, showingFrom: .zero, to: CGPoint(x: 0.25, y: 0)) != nil)
  }
}
