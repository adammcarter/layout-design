import AppKit
import CoreBehaviour
import Testing
@testable import CanvasView

/// The range AppKit's own scrolling travels over: two fingers and a mouse wheel take it from
/// the clip view's `documentRect`, not from its `constrainBoundsRect`. So that range, as the
/// place the room may start from, is exactly the room's limits on both axes; a range wider
/// than the limits lets a swipe run past them on its way.
@MainActor
struct CanvasScrollRangeTests {
  /// Far closer than any pixel, on screen: the two must agree exactly, not nearly.
  static let exactly: CGFloat = 0.001

  /// Smaller than the room, bigger both ways, wider only, taller only, and shorter than the
  /// strip both ways.
  nonisolated static let drawings = [
    CGSize(width: 330, height: 170),
    CGSize(width: 1600, height: 1200),
    CGSize(width: 1600, height: 300),
    CGSize(width: 300, height: 1600),
    CGSize(width: 80, height: 80),
  ]

  @Test(arguments: drawings, [0.1, 1, 4] as [CGFloat])
  func `the range AppKit scrolls over is exactly the room's limits on both axes`(
    drawing: CGSize,
    zoom: CGFloat,
  ) throws {
    let view = CanvasScrollView.laidOut(
      width: drawing.width,
      height: drawing.height,
      insets: CanvasRoamTests.bars,
    )

    view.magnification = zoom

    let limits = try #require(RoamLimits(of: view))
    let miss = view.scrollRangeMiss(from: limits)
    #expect(
      miss < Self.exactly,
      "the range \(view.contentView.documentRect) is \(miss) points off the limits \(limits)",
    )
  }

  @Test(arguments: [0.1, 1, 4] as [CGFloat])
  func `the range AppKit scrolls over an empty diagram is exactly its limits`(
    zoom: CGFloat,
  ) throws {
    let view = CanvasScrollView.laidOut(
      scene: DiagramScene(shapes: [], connectors: [], notes: [], bounds: nil),
      insets: CanvasRoamTests.bars,
    )

    view.magnification = zoom

    let limits = try #require(RoamLimits(of: view))
    let miss = view.scrollRangeMiss(from: limits)
    #expect(
      miss < Self.exactly,
      "the range \(view.contentView.documentRect) is \(miss) points off the limits \(limits)",
    )
  }

  @Test(
    arguments: [
      CGSize(width: 1600, height: 1200),
      CGSize(width: 1600, height: 300),
      CGSize(width: 300, height: 1600),
    ],
    [1, 4] as [CGFloat],
  )
  func `with an always-shown scroll bar the limits are those of the room the clip view has`(
    drawing: CGSize,
    zoom: CGFloat,
  ) throws {
    let view = CanvasScrollView.laidOut(
      width: drawing.width,
      height: drawing.height,
      insets: CanvasRoamTests.bars,
      style: .legacy,
    )
    view.magnification = zoom
    view.layoutSubtreeIfNeeded()
    // The window's bars leave 750 by 520; a bar takes its share of that.
    let room = view.roomOnScreen.size
    try #require(
      room.width < 750 || room.height < 520,
      "no bar takes room: the room is \(room)",
    )
    let limits = try #require(RoamLimits(of: view))

    view.drawing.scroll(CGPoint(x: -CanvasPanTests.far, y: -CanvasPanTests.far))
    let least = view.contentView.bounds.origin
    view.drawing.scroll(CGPoint(x: CanvasPanTests.far, y: CanvasPanTests.far))
    let greatest = view.contentView.bounds.origin

    let leastMiss = limits.miss(least, from: limits.origin(across: .least, down: .least))
    let greatestMiss = limits.miss(
      greatest,
      from: limits.origin(across: .greatest, down: .greatest),
    )
    let rangeMiss = view.scrollRangeMiss(from: limits)
    #expect(leastMiss < 0.5, "up and left it stops at \(least); the limits are \(limits)")
    #expect(greatestMiss < 0.5, "down and right it stops at \(greatest); they are \(limits)")
    #expect(rangeMiss < Self.exactly, "the range \(view.contentView.documentRect) is off")
  }

  @Test(arguments: drawings, [0.1, 1, 4] as [CGFloat])
  func `in a window smaller than the strip the range is real and covers the whole drawing`(
    drawing: CGSize,
    zoom: CGFloat,
  ) {
    let view = CanvasScrollView.laidOut(
      width: drawing.width,
      height: drawing.height,
      in: CGSize(width: 60, height: 40),
    )

    view.magnification = zoom

    #expect(view.scrollRangeIsSane, "the range is \(view.contentView.documentRect)")
  }
}
