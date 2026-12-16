import AppKit
import CoreGeometry
import Testing
@testable import CanvasView

/// Zooming to show a rectangle on a canvas that is in a window, as Zoom to Selection does: the
/// canvas glides there by the path Zoom to Fit takes, played here by hand with no clock.
@MainActor
struct CanvasGlideToAreaTests {
  /// A rectangle that 800 / 480 shows in the 800 by 600 room: 400 + 80 across fills it.
  private static let area = Rect(x: 1000, y: 700, width: 400, height: 100)
  private static let target: CGFloat = 800.0 / 480

  /// The rectangle's middle in the drawing, which starts 40 before the scene's bounds.
  private static let middle = CGPoint(x: 1240, y: 790)

  private static func isClose(
    _ value: CGFloat,
    _ expected: CGFloat,
  ) -> Bool {
    abs(value - expected) < 0.01
  }

  @Test
  func `zoom to a rectangle glides through the zooms between and ends exactly at its target`() {
    let stage = GlideStage(width: 3200, height: 2400)

    stage.zoom.zoom(toShow: Self.area)
    #expect(stage.view.isGliding)
    // The readout reads where the canvas is going from the first moment.
    #expect(Self.isClose(stage.zoom.scale, Self.target))
    let frames = stage.play()

    let middle = stage.view.pointUnderMiddle
    #expect(frames.contains { $0.zoom > 1.05 && $0.zoom < Self.target - 0.05 })
    #expect(frames.allSatisfy { $0.zoom >= 1 - 0.001 && $0.zoom <= Self.target + 0.001 })
    #expect(!stage.view.isGliding)
    #expect(Self.isClose(stage.view.magnification, Self.target))
    #expect(Self.isClose(middle.x, Self.middle.x), "\(middle)")
    #expect(Self.isClose(middle.y, Self.middle.y), "\(middle)")
    stage.close()
  }

  @Test
  func `zoom to a rectangle glides straight there, holding the point both views share`() throws {
    let stage = GlideStage(width: 3200, height: 2400)
    let start = stage.view.contentView.bounds.origin
    let end = CGPoint(x: Self.middle.x - 400 / Self.target, y: Self.middle.y - 300 / Self.target)
    let (from, to): (CGFloat, CGFloat) = (1, Self.target)
    let held = CGPoint(
      x: (start.x * from - end.x * to) / (from - to),
      y: (start.y * from - end.y * to) / (from - to),
    )

    stage.zoom.zoom(toShow: Self.area)
    let frames = stage.play()

    let between = frames.filter { $0.zoom > 1.01 && $0.zoom < Self.target - 0.01 }
    try #require(!between.isEmpty, "no frame was seen part of the way, of \(frames.count)")
    for frame in between {
      let expected = CGPoint(
        x: held.x - (held.x - start.x) * from / frame.zoom,
        y: held.y - (held.y - start.y) * from / frame.zoom,
      )
      let miss = max(abs(frame.origin.x - expected.x), abs(frame.origin.y - expected.y))
      #expect(
        miss * frame.zoom < 1,
        "at \(frame.zoom) it shows from \(frame.origin), not \(expected)",
      )
    }
    let shown = stage.view.contentView.bounds.origin
    #expect(Self.isClose(shown.x, end.x) && Self.isClose(shown.y, end.y), "\(shown), not \(end)")
    stage.close()
  }

  @Test
  func `with Reduce Motion on, zoom to a rectangle goes there at once`() {
    let stage = GlideStage(width: 3200, height: 2400)
    stage.view.prefersLessMotion = { true }

    stage.zoom.zoom(toShow: Self.area)

    let middle = stage.view.pointUnderMiddle
    #expect(!stage.view.isGliding)
    #expect(Self.isClose(stage.view.magnification, Self.target))
    #expect(Self.isClose(middle.x, Self.middle.x) && Self.isClose(middle.y, Self.middle.y))
    stage.close()
  }

  @Test
  func `after a glide to a rectangle the view is the person's, not fitted again`() {
    let stage = GlideStage(width: 3200, height: 2400)
    stage.zoom.zoomToFit()
    _ = stage.play()

    stage.zoom.zoom(toShow: Self.area)
    _ = stage.play()
    stage.resize(to: CGSize(width: 400, height: 600))

    #expect(stage.view.following == .person)
    #expect(Self.isClose(stage.view.magnification, Self.target))
    #expect(Self.isClose(stage.zoom.scale, Self.target))
    stage.close()
  }
}
