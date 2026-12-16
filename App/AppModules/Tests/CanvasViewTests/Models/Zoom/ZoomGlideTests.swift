import CoreGraphics
import Testing
@testable import CanvasView

struct ZoomGlideTests {
  /// One view of a drawing: the zoom, and the corner of the drawing it shows from.
  struct Shown {
    let zoom: CGFloat
    let origin: CGPoint
  }

  private static func isClose(
    _ value: CGFloat,
    _ expected: CGFloat,
  ) -> Bool {
    abs(value - expected) < 0.0001
  }

  @Test(
    arguments: [
      (0.1, 4.0),
      (4.0, 0.1),
      (1.0, 1.25),
    ] as [(CGFloat, CGFloat)],
  )
  func `a glide starts at one zoom and ends at the other`(
    from: CGFloat,
    to: CGFloat,
  ) throws {
    let glide = try #require(ZoomGlide(from: from, showingFrom: .zero, to: to, holding: .zero))

    #expect(Self.isClose(glide.amount(at: 0), from))
    #expect(Self.isClose(glide.amount(at: 1), to))
  }

  @Test(
    arguments: zip(
      [
        (0.1, 4.0),
        (4.0, 0.1),
        (1.0, 4.0),
      ] as [(CGFloat, CGFloat)],
      [0.6325, 0.6325, 2.0] as [CGFloat],
    ),
  )
  func `half way along, a glide has made half the change in proportion`(
    ends: (from: CGFloat, to: CGFloat),
    half: CGFloat,
  ) throws {
    let glide = try #require(ZoomGlide(
      from: ends.from,
      showingFrom: .zero,
      to: ends.to,
      holding: .zero,
    ))

    #expect(Self.isClose(glide.amount(at: 0.5), half))
  }

  @Test
  func `every equal part of a glide changes the zoom by the same proportion`() throws {
    let glide = try #require(ZoomGlide(from: 0.1, showingFrom: .zero, to: 4, holding: .zero))

    let first = glide.amount(at: 0.25) / glide.amount(at: 0)
    let last = glide.amount(at: 1) / glide.amount(at: 0.75)
    #expect(Self.isClose(first, last))
  }

  @Test(arguments: [1.0, 1.0005, 0.9995] as [CGFloat])
  func `there is no glide between zooms that are as good as the same`(to: CGFloat) {
    #expect(ZoomGlide(from: 1, showingFrom: .zero, to: to, holding: .zero) == nil)
    #expect(ZoomGlide(from: 1, showingFrom: .zero, to: to, showingFrom: .zero) == nil)
  }

  @Test(
    arguments: [
      (
        Shown(zoom: 1, origin: CGPoint(x: 9000, y: 7000)),
        Shown(zoom: 0.1, origin: CGPoint(x: 0, y: 0)),
      ),
      (
        Shown(zoom: 0.5, origin: CGPoint(x: 0, y: -300)),
        Shown(zoom: 2, origin: CGPoint(x: 700, y: 100)),
      ),
      (
        Shown(zoom: 4, origin: CGPoint(x: 120, y: 80)),
        Shown(zoom: 1, origin: CGPoint(x: -235, y: -241)),
      ),
    ],
  )
  func `a glide from one view to another turns about the point they share`(
    start: Shown,
    end: Shown,
  ) throws {
    let glide = try #require(
      ZoomGlide(
        from: start.zoom,
        showingFrom: start.origin,
        to: end.zoom,
        showingFrom: end.origin,
      ),
    )

    // Where the point sits in the window, measured from the corner each view shows from.
    let before = CGPoint(
      x: (glide.anchor.x - start.origin.x) * start.zoom,
      y: (glide.anchor.y - start.origin.y) * start.zoom,
    )
    let after = CGPoint(
      x: (glide.anchor.x - end.origin.x) * end.zoom,
      y: (glide.anchor.y - end.origin.y) * end.zoom,
    )
    #expect(Self.isClose(before.x, after.x))
    #expect(Self.isClose(before.y, after.y))
  }

  @Test(
    arguments: [
      (0.25, 4.0),
      (4.0, 0.25),
      (0.75, 1.0),
      (3.0, 4.0),
    ] as [(CGFloat, CGFloat)],
  )
  func `a glide begins and ends exactly on its two zooms`(
    from: CGFloat,
    to: CGFloat,
  ) throws {
    let glide = try #require(ZoomGlide(from: from, showingFrom: .zero, to: to, holding: .zero))

    #expect(glide.amount(at: 0) == from)
    #expect(glide.amount(at: 1) == to)
  }

  @Test(arguments: [0.25, 0.4, 1.0, 2.7, 4.0] as [CGFloat])
  func `a glide keeps its point at the same place in the window at every zoom on the way`(
    amount: CGFloat,
  ) throws {
    let start = CGPoint(x: 1200, y: -40)
    let held = CGPoint(x: 2800, y: 1140)
    let glide = try #require(ZoomGlide(from: 0.25, showingFrom: start, to: 4, holding: held))

    // Where the point sits in the window: how far it is from the corner shown, at the zoom.
    let shown = glide.origin(at: amount)
    #expect(Self.isClose((held.x - shown.x) * amount, (held.x - start.x) * 0.25))
    #expect(Self.isClose((held.y - shown.y) * amount, (held.y - start.y) * 0.25))
  }

  @Test
  func `a glide from one view to another ends showing the drawing from the other`() throws {
    let start = CGPoint(x: 9000, y: 7000)
    let end = CGPoint(x: -120, y: -260)
    let glide = try #require(ZoomGlide(from: 1, showingFrom: start, to: 0.1, showingFrom: end))

    let first = glide.origin(at: 1)
    let last = glide.origin(at: 0.1)
    #expect(Self.isClose(first.x, start.x))
    #expect(Self.isClose(first.y, start.y))
    #expect(Self.isClose(last.x, end.x))
    #expect(Self.isClose(last.y, end.y))
  }
}
