import CoreGeometry
import CoreGraphics
import Testing
@testable import CanvasView

/// Where the changes chip goes: the least pan at the zoom the canvas has when the changed items
/// fit, else out only as far as shows the items alone, never in.
extension CanvasRevealTests {
  /// An 800 by 600 room at 100%.
  private nonisolated static let changedRoom = Rect(x: 0, y: 0, width: 800, height: 600)

  @Test(arguments: pans)
  func `changed items that fit are panned into view at the same zoom`(reveal: Reveal) throws {
    let shown = try #require(CanvasReveal(
      showingChanged: reveal.added,
      from: reveal.visible,
      at: reveal.zoom,
    ))

    #expect(shown.area == reveal.area)
    #expect(shown.zoom == reveal.zoom)
  }

  // The margin of 40 is round each item; the items alone are shown, not what was in view.
  @Test(arguments: [
    (
      [Rect(x: 2000, y: 0, width: 1000, height: 100)],
      CGFloat(1),
      Rect(x: 1960, y: -40, width: 1080, height: 180),
      800.0 / 1080,
    ),
    (
      [
        Rect(x: -600, y: 100, width: 100, height: 40),
        Rect(x: 1300, y: 100, width: 100, height: 40),
      ],
      CGFloat(1),
      Rect(x: -640, y: 60, width: 2080, height: 120),
      800.0 / 2080,
    ),
    (
      [Rect(x: 3000, y: 0, width: 2000, height: 100)],
      CGFloat(0.5),
      Rect(x: 2960, y: -40, width: 2080, height: 180),
      800.0 / 2080,
    ),
  ])
  func `changed items too big for the window are shown alone, zoomed out only that far`(
    changed: [Rect],
    zoom: CGFloat,
    area: Rect,
    shownAt: CGFloat,
  ) throws {
    let visible = Rect(
      x: 0,
      y: 0,
      width: Self.changedRoom.size.width / zoom,
      height: Self.changedRoom.size.height / zoom,
    )

    let shown = try #require(CanvasReveal(showingChanged: changed, from: visible, at: zoom))

    #expect(shown.area == area)
    #expect(abs(shown.zoom - shownAt) < 0.000_1, "\(shown.zoom)")
    #expect(shown.zoom < zoom)
  }

  @Test(arguments: [CGFloat(0.5), 1, 2])
  func `showing changed items never zooms in`(zoom: CGFloat) throws {
    let visible = Rect(x: 0, y: 0, width: 800 / zoom, height: 600 / zoom)
    let far = Rect(x: visible.maxX + 500, y: 10, width: 20, height: 10)

    let shown = try #require(CanvasReveal(showingChanged: [far], from: visible, at: zoom))

    #expect(shown.zoom == zoom)
  }
}
