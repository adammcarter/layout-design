import AppKit
import Testing
@testable import CanvasView

/// Zooms made with a control on a canvas that is in a window. There the canvas glides to its
/// new zoom; a canvas with no window goes at once, which the other zoom tests cover.
@MainActor
struct CanvasGlideTests {
  /// The steps a control makes one stop at a time.
  enum Step {
    case zoomIn
    case zoomOut

    @MainActor
    func make(on zoom: CanvasZoom) {
      switch self {
      case .zoomIn: zoom.zoomIn()
      case .zoomOut: zoom.zoomOut()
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
  func `a zoom by the control glides, passing through the zooms in between`() {
    let stage = GlideStage(width: 6400, height: 4800)
    stage.view.magnification = 0.5

    stage.zoom.zoomIn()
    #expect(stage.view.isGliding)
    let frames = stage.play()

    let zooms = frames.map(\.zoom)
    #expect(zooms.contains { $0 > 0.51 && $0 < 0.74 })
    #expect(zooms == zooms.sorted())
    #expect(!stage.view.isGliding)
    #expect(Self.isClose(stage.view.magnification, 0.75))
    stage.close()
  }

  @Test
  func `a zoom by the control that AppKit's animator plays glides from where it was to its target`(
  ) async {
    let stage = GlideStage(width: 6400, height: 4800, player: .animator)
    stage.view.magnification = 0.5

    stage.zoom.zoomIn()
    // Gliding from the first moment, and still where it was: the animator moves it later.
    #expect(stage.view.isGliding)
    #expect(Self.isClose(stage.view.magnification, 0.5))
    await stage.glideEnded()

    #expect(!stage.view.isGliding)
    #expect(Self.isClose(stage.view.magnification, 0.75))
    #expect(Self.isClose(stage.zoom.scale, 0.75))
    stage.close()
  }

  @Test
  func `while the canvas glides the control reads where it is going`() {
    let stage = GlideStage(width: 6400, height: 4800)
    stage.view.magnification = 0.5

    stage.zoom.zoomIn()
    #expect(Self.isClose(stage.zoom.scale, 0.75))
    #expect(stage.zoom.stop == 0.75)
    let frames = stage.play()

    #expect(frames.count > 1)
    #expect(
      frames.allSatisfy { frame in
        Self.isClose(frame.readout, 0.75)
      },
    )
    #expect(Self.isClose(stage.zoom.scale, 0.75))
    stage.close()
  }

  @Test(
    arguments: [
      (Step.zoomIn, 1.5),
      (Step.zoomOut, 0.5),
    ],
  )
  func `two steps in a row go two stops on`(
    step: Step,
    end: Double,
  ) {
    let stage = GlideStage(width: 6400, height: 4800)
    stage.view.magnification = 1

    step.make(on: stage.zoom)
    step.make(on: stage.zoom)
    #expect(Self.isClose(stage.zoom.scale, end))
    _ = stage.play()

    #expect(Self.isClose(stage.view.magnification, end))
    #expect(Self.isClose(stage.zoom.scale, end))
    stage.close()
  }

  @Test(
    arguments: [
      (Step.zoomIn, 1.5),
      (Step.zoomOut, 0.5),
    ],
  )
  func `a step made part way through a glide goes on from where the glide was going`(
    step: Step,
    end: Double,
  ) {
    let stage = GlideStage(width: 6400, height: 4800)
    stage.view.magnification = 1

    step.make(on: stage.zoom)
    stage.move(to: 0.5)
    step.make(on: stage.zoom)
    #expect(stage.view.isGliding)
    #expect(Self.isClose(stage.zoom.scale, end))
    let frames = stage.play()

    #expect(
      frames.allSatisfy { frame in
        Self.isClose(frame.readout, end)
      },
    )
    #expect(Self.isClose(stage.view.magnification, end))
    #expect(Self.isClose(stage.zoom.scale, end))
    stage.close()
  }

  @Test
  func `a glide that takes over from another runs its whole length`() {
    let stage = GlideStage(width: 6400, height: 4800)
    stage.view.magnification = 1

    stage.zoom.zoom(to: 2)
    stage.move(to: 0.5)
    stage.zoom.zoom(to: 4)
    let frames = stage.play()

    // The first glide's ending arrives while the second is under way, and must not end it:
    // the second is seen well along its way, not only where it began.
    let zooms = frames.map(\.zoom)
    #expect(zooms.contains { $0 > 2.2 && $0 < 3.8 })
    #expect(zooms == zooms.sorted())
    #expect(Self.isClose(stage.view.magnification, 4))
    stage.close()
  }

  @Test
  func `on its way to a limit the control already says it can go no further`() {
    let stage = GlideStage(width: 6400, height: 4800)
    stage.view.magnification = 3

    stage.zoom.zoomIn()
    #expect(!stage.zoom.canZoomIn)
    stage.zoom.zoomIn()
    _ = stage.play()

    #expect(Self.isClose(stage.view.magnification, 4))
    stage.close()
  }

  @Test(
    arguments: [
      (0.25, 4.0),
      (4.0, 0.25),
    ],
  )
  func `a glide holds the middle of the room still all the way, bars allowed for`(
    start: Double,
    end: Double,
  ) {
    // Big enough that the drawing is wider and taller than the room at both zooms.
    let stage = GlideStage(width: 6400, height: 4800, topInset: 60)
    stage.view.magnification = start
    stage.view.drawing.scroll(CGPoint(x: 1600, y: 1300))
    let held = stage.view.pointUnderMiddle

    stage.zoom.zoom(to: end)
    let frames = stage.play(holding: held)

    let rest = stage.view.pointUnderMiddle
    let worst = frames.map(\.drift).max() ?? 0
    #expect(frames.count > 3)
    // Measured: a sixth of a point on the way and none at rest. Placing each frame from the
    // frame before, as the system's own zoom about a point does, let it wander a whole point.
    #expect(worst < 0.5, "the middle moved \(worst) points on screen")
    #expect(Self.isClose(stage.view.magnification, end))
    #expect(abs(rest.x - held.x) * end < 0.5)
    #expect(abs(rest.y - held.y) * end < 0.5)
    stage.close()
  }

  @Test(arguments: [0.5, 0.25, 0.1] as [CGFloat])
  func `a small drawing glides out about the middle of the room the bars leave, and rests there`(
    zoom: CGFloat,
  ) {
    let stage = GlideStage(width: 330, height: 170, topInset: 60)

    stage.zoom.zoom(to: zoom)
    let frames = stage.play()

    // The middle of the drawing, in the view's own points. The room is 800 by 540, 60 down.
    let shown = stage.view.contentView.bounds
    let across = (stage.view.drawing.frame.midX - shown.minX) * zoom
    let down = (stage.view.drawing.frame.midY - shown.minY) * zoom
    #expect(frames.count > 3)
    #expect(Self.isClose(stage.view.magnification, zoom))
    #expect(abs(across - 400) < 1, "the middle is \(across) across")
    #expect(abs(down - 330) < 1, "the middle is \(down) down")
    stage.close()
  }

  @Test(arguments: zip([0.5, 2, 0.25] as [CGFloat], [2, 0.5, 1] as [CGFloat]))
  func `a big drawing keeps what is under the middle of the room there, between any two zooms`(
    from: CGFloat,
    to: CGFloat,
  ) {
    let stage = GlideStage(width: 6000, height: 5000, topInset: 60)
    stage.zoom.zoom(to: from)
    _ = stage.play()
    stage.view.contentView.scroll(to: CGPoint(x: 1000, y: 700))
    stage.view.reflectScrolledClipView(stage.view.contentView)
    // The room is 800 by 540 and starts 60 down: its middle is 400 across and 330 down the
    // view. AppKit says which point of the drawing is there; none of the canvas's sums do.
    let middle = CGPoint(x: 400, y: stage.view.isFlipped ? 330 : 600 - 330)
    let before = stage.view.drawing.convert(middle, from: stage.view)

    stage.zoom.zoom(to: to)
    let frames = stage.play()

    let after = stage.view.drawing.convert(middle, from: stage.view)
    #expect(frames.count > 3)
    #expect(Self.isClose(stage.view.magnification, to))
    #expect(abs(after.x - before.x) * to < 1, "moved \((after.x - before.x) * to) across")
    #expect(abs(after.y - before.y) * to < 1, "moved \((after.y - before.y) * to) down")
    stage.close()
  }

  @Test
  func `after a glide the drawing no longer follows the window`() {
    let stage = GlideStage(width: 1600, height: 600)
    stage.view.magnification = 0.5

    stage.zoom.zoomIn()
    _ = stage.play()
    stage.resize(to: CGSize(width: 400, height: 600))

    #expect(Self.isClose(stage.view.magnification, 0.75))
    stage.close()
  }

  @Test(
    arguments: [
      NSScrollView.willStartLiveMagnifyNotification,
      NSScrollView.willStartLiveScrollNotification,
      NSScrollView.didLiveScrollNotification,
    ],
  )
  func `the person's own pinch or pan ends a glide where it is`(
    signal: Notification.Name,
  ) {
    let stage = GlideStage(width: 6400, height: 4800)
    stage.view.magnification = 1
    stage.zoom.zoom(to: 4)
    stage.move(to: 0.5)

    NotificationCenter.default.post(name: signal, object: stage.view)

    let stopped = stage.view.magnification
    #expect(!stage.view.isGliding)
    #expect(stopped > 1.005 && stopped < 3.9)
    #expect(Self.isClose(stage.zoom.scale, stopped))
    // The frames AppKit still has to play, and its report of the end, move nothing.
    _ = stage.play()
    #expect(Self.isClose(stage.view.magnification, stopped))
    stage.close()
  }

  @Test
  func `with less motion asked for, a zoom by the control happens at once`() {
    let stage = GlideStage(width: 6400, height: 4800)
    stage.view.prefersLessMotion = {
      true
    }
    stage.view.magnification = 0.5

    stage.zoom.zoomIn()

    #expect(!stage.view.isGliding)
    #expect(Self.isClose(stage.view.magnification, 0.75))
    stage.close()
  }

  @Test
  func `a zoom to where the canvas already is does not glide`() {
    let stage = GlideStage(width: 6400, height: 4800)
    stage.view.magnification = 2

    stage.zoom.zoom(to: 2)

    #expect(!stage.view.isGliding)
    #expect(Self.isClose(stage.view.magnification, 2))
    stage.close()
  }

  @Test
  func `a glide to an amount past a limit ends at the limit`() {
    let stage = GlideStage(width: 6400, height: 4800)
    stage.view.magnification = 1

    stage.zoom.zoom(to: 9)
    #expect(Self.isClose(stage.zoom.scale, 4))
    _ = stage.play()

    #expect(Self.isClose(stage.view.magnification, 4))
    stage.close()
  }
}
