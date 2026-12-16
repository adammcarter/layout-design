import AppKit
import Testing
@testable import CanvasView

/// Zoom to Fit on a canvas that is in a window: the canvas glides to the whole drawing, in
/// the middle of the room, never above actual size.
@MainActor
struct CanvasGlideToFitTests {
  /// The ways the room or the drawing changes size under a glide.
  enum Change: CaseIterable {
    case narrowerWindow
    case widerDrawing

    @MainActor
    func make(on stage: GlideStage) {
      switch self {
      case .narrowerWindow:
        stage.resize(to: CGSize(width: 400, height: 600))
      case .widerDrawing:
        stage.view.scene = GlideStage.scene(width: 3200, height: 600)
      }
    }
  }

  private static func isClose(
    _ value: CGFloat,
    _ expected: CGFloat,
  ) -> Bool {
    abs(value - expected) < 0.01
  }

  @Test
  func `zoom to fit glides back to the whole drawing, in the middle`() {
    let stage = GlideStage(width: 1600, height: 600)
    // Whole at 50%, the 800 by 600 room shows 1600 by 1200 of the drawing: all of its width,
    // and its 600 of height with 300 above and below.
    let whole = CGRect(x: 0, y: -300, width: 1600, height: 1200)
    stage.zoom.zoom(to: 2)
    _ = stage.play()
    stage.view.drawing.scroll(CGPoint(x: 700, y: 100))

    stage.zoom.zoomToFit()
    #expect(stage.view.isGliding)
    #expect(Self.isClose(stage.zoom.scale, 0.5))
    let frames = stage.play()

    let shown = stage.view.contentView.bounds
    #expect(frames.contains { $0.zoom > 0.55 && $0.zoom < 1.9 })
    #expect(Self.isClose(stage.view.magnification, 0.5))
    #expect(Self.isClose(shown.minX, whole.minX))
    #expect(Self.isClose(shown.minY, whole.minY))
    #expect(Self.isClose(shown.width, whole.width))
    #expect(Self.isClose(shown.height, whole.height))
    stage.close()
  }

  @Test
  func `zoom to fit that AppKit's animator plays glides from 100% to the whole drawing`() async {
    let stage = GlideStage(width: 1600, height: 600, player: .animator)

    stage.zoom.zoomToFit()
    // Gliding from the first moment, and still where it was: the animator moves it later.
    #expect(stage.view.isGliding)
    #expect(Self.isClose(stage.view.magnification, 1))
    #expect(Self.isClose(stage.zoom.scale, 0.5))
    await stage.glideEnded()

    let shown = stage.view.contentView.bounds
    #expect(!stage.view.isGliding)
    #expect(Self.isClose(stage.view.magnification, 0.5))
    #expect(Self.isClose(shown.minX, 0))
    #expect(Self.isClose(shown.midY, stage.view.drawing.frame.midY))
    stage.close()
  }

  @Test
  func `zoom to fit straight after opening glides from 100% to the whole drawing`() {
    let stage = GlideStage(width: 1600, height: 600)

    stage.zoom.zoomToFit()
    #expect(stage.view.isGliding)
    #expect(Self.isClose(stage.zoom.scale, 0.5))
    let frames = stage.play()

    let shown = stage.view.contentView.bounds
    #expect(frames.contains { $0.zoom > 0.55 && $0.zoom < 0.95 })
    #expect(Self.isClose(stage.view.magnification, 0.5))
    #expect(Self.isClose(shown.minX, 0))
    #expect(Self.isClose(shown.midY, stage.view.drawing.frame.midY))
    stage.close()
  }

  @Test
  func `zoom to fit glides toward the whole drawing in the middle all the way`() throws {
    let stage = GlideStage(width: 1600, height: 600)
    // Opened at 100%, it shows from the drawing's corner. Whole at 50%, it shows from 0 across
    // and 300 above, the drawing in the middle of the room's height.
    let start = stage.view.contentView.bounds.origin
    let end = CGPoint(x: 0, y: -300)
    let (from, to): (CGFloat, CGFloat) = (1, 0.5)
    // The one point of the drawing at the same place on screen at both ends stays there all
    // the way, so at each zoom the canvas shows from a known place.
    let held = CGPoint(
      x: (start.x * from - end.x * to) / (from - to),
      y: (start.y * from - end.y * to) / (from - to),
    )

    stage.zoom.zoomToFit()
    let frames = stage.play()

    let between = frames.filter { $0.zoom > 0.51 && $0.zoom < 0.99 }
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
    stage.close()
  }

  @Test
  func `zoom to fit on a drawing too big to show whole glides straight to its top corner`(
  ) throws {
    // At the smallest zoom this drawing is still twice the room each way.
    let stage = GlideStage(width: 16000, height: 12000)
    let opened = stage.view.contentView.bounds.origin
    stage.zoom.zoom(to: 1)
    _ = stage.play()
    stage.view.drawing.scroll(CGPoint(x: 9000, y: 7000))

    stage.zoom.zoomToFit()
    // A hundred parts, so the last look is a hundredth of the way from the end, as AppKit's
    // last frame of an eased glide is about.
    let frames = stage.play(in: 100)

    // The last look before the glide ended: nearly there, so it does not jump at the end.
    let last = try #require(frames.last)
    let shown = stage.view.contentView.bounds.origin
    #expect(Self.isClose(stage.view.magnification, 0.1))
    #expect(Self.isClose(shown.x, opened.x))
    #expect(Self.isClose(shown.y, opened.y))
    #expect(abs(last.origin.x - opened.x) * last.zoom < 60)
    #expect(abs(last.origin.y - opened.y) * last.zoom < 60)
    stage.close()
  }

  @Test
  func `zoom to fit never glides above actual size`() {
    let stage = GlideStage(width: 330, height: 170)
    stage.zoom.zoom(to: 3)
    _ = stage.play()

    stage.zoom.zoomToFit()
    let frames = stage.play()

    #expect(!frames.isEmpty)
    #expect(Self.isClose(stage.view.magnification, 1))
    stage.close()
  }

  @Test
  func `after a glide to fit the drawing follows the window again`() {
    let stage = GlideStage(width: 1600, height: 600)
    stage.zoom.zoomIn()
    _ = stage.play()

    stage.zoom.zoomToFit()
    _ = stage.play()
    stage.resize(to: CGSize(width: 400, height: 600))

    #expect(Self.isClose(stage.view.magnification, 0.25))
    #expect(Self.isClose(stage.zoom.scale, 0.25))
    stage.close()
  }

  @Test(arguments: Change.allCases)
  func `a change of size during a glide to fit shows the whole drawing at once`(
    change: Change,
  ) {
    let stage = GlideStage(width: 1600, height: 600)
    stage.zoom.zoom(to: 2)
    _ = stage.play()
    stage.zoom.zoomToFit()
    stage.move(to: 0.5)

    change.make(on: stage)

    #expect(!stage.view.isGliding)
    #expect(Self.isClose(stage.view.magnification, 0.25))
    #expect(Self.isClose(stage.zoom.scale, 0.25))
    // The frames AppKit still has to play, and its report of the end, move nothing.
    _ = stage.play()
    #expect(Self.isClose(stage.view.magnification, 0.25))
    stage.close()
  }
}
