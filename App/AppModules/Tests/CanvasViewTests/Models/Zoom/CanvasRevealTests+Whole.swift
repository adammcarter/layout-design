import CoreGeometry
import CoreGraphics
import Testing
@testable import CanvasView

/// Where the canvas goes to show one item asked for by name: nowhere while it is wholly in view;
/// else the least pan at the zoom it has that brings it, with the margin Zoom to Fit leaves,
/// wholly into view, even when part of it was in view already; centred where it does not fit;
/// never a zoom.
extension CanvasRevealTests {
  @Test(arguments: [
    Rect(x: 100, y: 100, width: 100, height: 40),
    Rect(x: 0, y: 0, width: 800, height: 600),
  ])
  func `an item wholly in view moves nothing`(frame: Rect) {
    let room = Rect(x: 0, y: 0, width: 800, height: 600)

    #expect(CanvasReveal(showingWhole: [frame], from: room, at: 1) == nil)
  }

  @Test(arguments: pans)
  func `an item out of view is panned into view at the same zoom`(reveal: Reveal) throws {
    let shown = try #require(CanvasReveal(
      showingWhole: reveal.added,
      from: reveal.visible,
      at: reveal.zoom,
    ))

    #expect(shown.area == reveal.area)
    #expect(shown.zoom == reveal.zoom)
  }

  @Test
  func `an item partly in view is panned until it is whole, with the margin`() throws {
    let room = Rect(x: 0, y: 0, width: 800, height: 600)
    let partly = Rect(x: 760, y: 100, width: 100, height: 40)

    let shown = try #require(CanvasReveal(showingWhole: [partly], from: room, at: 1))

    #expect(shown.area == Rect(x: 100, y: 0, width: 800, height: 600))
    #expect(shown.zoom == 1)
  }

  // The item with its margin is wider than the room, so it is centred across; it fits down, so
  // the least pan brings its margin above into view.
  @Test(arguments: [CGFloat(0.5), 1, 2])
  func `items too big for the window are centred where they do not fit, at the same zoom`(
    zoom: CGFloat,
  ) throws {
    let room = Rect(x: 0, y: 0, width: 800, height: 600)
    let wide = Rect(x: 2000, y: 0, width: 1000 * 2 / zoom, height: 100)
    let middle = wide.minX + wide.size.width / 2

    let shown = try #require(CanvasReveal(showingWhole: [wide], from: room, at: zoom))

    #expect(shown.area == Rect(x: middle - 400, y: -40, width: 800, height: 600))
    #expect(shown.zoom == zoom)
  }
}
