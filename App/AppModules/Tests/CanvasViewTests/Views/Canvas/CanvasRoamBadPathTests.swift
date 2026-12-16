import AppKit
import CoreBehaviour
import Testing
@testable import CanvasView

/// The room past the drawing where sizes go wrong: a window smaller than the strip, an empty
/// diagram, a drawing of no size, bars bigger than the window, the zoom at its limits.
@MainActor
struct CanvasRoamBadPathTests {
  /// Further than any limit, at any zoom.
  static let far: CGFloat = 1_000_000

  /// The four corners a pan can be pushed to.
  static let corners = [
    CGPoint(x: -far, y: -far),
    CGPoint(x: far, y: -far),
    CGPoint(x: -far, y: far),
    CGPoint(x: far, y: far),
  ]

  @Test(
    arguments: [
      CGSize(width: 330, height: 170),
      CGSize(width: 80, height: 80),
      CGSize(width: 1600, height: 1200),
    ],
  )
  func `a window smaller than the strip neither breaks nor loses the drawing`(
    drawing: CGSize,
  ) {
    let view = CanvasScrollView.laidOut(
      width: drawing.width,
      height: drawing.height,
      in: CGSize(width: 60, height: 40),
    )

    for corner in Self.corners {
      view.drawing.scroll(corner)

      let seen = view.drawingInRoom
      #expect(seen.width > 0 && seen.height > 0, "pushed to \(corner) it shows \(seen)")
      #expect(view.scrollRangeIsSane, "the range is \(view.contentView.documentRect)")
    }
  }

  @Test
  func `an empty diagram can be pushed to its limits and stays whole in view`() throws {
    let view = CanvasScrollView(
      scene: DiagramScene(shapes: [], connectors: [], notes: [], bounds: nil),
    )
    view.scrollerStyle = .overlay
    view.automaticallyAdjustsContentInsets = false
    view.contentInsets = CanvasRoamTests.bars
    view.resize(to: CGSize(width: 800, height: 600))
    let limits = try #require(RoamLimits(of: view))

    for end in [RoamLimits.End.least, .greatest] {
      let far = end == .least ? -Self.far : Self.far
      view.drawing.scroll(CGPoint(x: far, y: far))

      let shown = view.contentView.bounds.origin
      let seen = view.drawingInRoom
      let expected = limits.origin(across: end, down: end)
      #expect(limits.miss(shown, from: expected) < 0.5, "it shows from \(shown), not \(expected)")
      #expect(abs(seen.width - 80) < 0.5 && abs(seen.height - 80) < 0.5, "it shows \(seen)")
    }
  }

  @Test
  func `a drawing of no size neither breaks nor leaves AppKit a broken range`() {
    let view = CanvasScrollView(scene: GlideStage.scene(width: 330, height: 170))
    view.drawing.setFrameSize(.zero)
    view.resize(to: CGSize(width: 800, height: 600))

    for corner in Self.corners {
      view.drawing.scroll(corner)

      let shown = view.contentView.bounds.origin
      #expect(shown.x.isFinite && shown.y.isFinite, "pushed to \(corner) it shows from \(shown)")
      #expect(view.scrollRangeIsSane, "the range is \(view.contentView.documentRect)")
    }
  }

  @Test
  func `bars bigger than the window neither break nor leave AppKit a broken range`() {
    let view = CanvasScrollView.laidOut(
      width: 330,
      height: 170,
      insets: NSEdgeInsets(top: 400, left: 500, bottom: 300, right: 400),
    )

    for corner in Self.corners {
      view.drawing.scroll(corner)
      view.zoom(to: 0.1)
      view.zoom(to: 4)

      let shown = view.contentView.bounds.origin
      #expect(shown.x.isFinite && shown.y.isFinite, "pushed to \(corner) it shows from \(shown)")
      #expect(view.scrollRangeIsSane, "the range is \(view.contentView.documentRect)")
    }
  }

  @Test(
    arguments: [CGSize(width: 800, height: 600), CGSize(width: 60, height: 40)],
    [0.1, 1, 4] as [CGFloat],
  )
  func `the range AppKit scrolls over is always real and covers the whole drawing`(
    window: CGSize,
    zoom: CGFloat,
  ) {
    let view = CanvasScrollView.laidOut(width: 1600, height: 300, in: window)

    view.zoom(to: zoom)
    let atRest = view.scrollRangeIsSane
    view.drawing.scroll(CGPoint(x: Self.far, y: -Self.far))

    #expect(atRest, "at rest the range is \(view.contentView.documentRect)")
    #expect(view.scrollRangeIsSane, "pushed, the range is \(view.contentView.documentRect)")
  }
}
