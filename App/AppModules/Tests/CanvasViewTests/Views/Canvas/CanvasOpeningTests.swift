import AppKit
import CoreBehaviour
import Testing
@testable import CanvasView

/// Where a diagram opens: at 100% whatever its size and the window's, in the middle of the
/// room on an axis where the drawing fits and from its start on an axis where it does not.
@MainActor
struct CanvasOpeningTests {
  /// The window's bars in the tests that have them: the room they leave is 760 by 540, and
  /// starts 40 across and 60 down.
  private static let bars = NSEdgeInsets(top: 60, left: 40, bottom: 0, right: 0)

  /// Close enough to 100% that the zoom a fit gives a drawing one point too big, 99.9%, is
  /// not mistaken for it.
  private static func isActualSize(_ magnification: CGFloat) -> Bool {
    abs(magnification - 1) < 0.0001
  }

  @Test(
    arguments: [
      (330.0, 170.0),
      (799.0, 599.0),
      (800.0, 600.0),
      (801.0, 600.0),
      (800.0, 601.0),
      (801.0, 601.0),
      (1600.0, 600.0),
      (800.0, 2400.0),
      (16000.0, 600.0),
      (16000.0, 12000.0),
    ],
  )
  func `a diagram opens at 100%, whatever its size`(
    width: Double,
    height: Double,
  ) {
    let view = CanvasScrollView.laidOut(width: width, height: height)

    #expect(Self.isActualSize(view.magnification), "it opened at \(view.magnification)")
  }

  @Test(
    arguments: [
      CGSize(width: 200, height: 150),
      CGSize(width: 800, height: 600),
      CGSize(width: 2000, height: 1500),
    ],
  )
  func `a diagram opens at 100%, whatever the size of the window`(window: CGSize) {
    let view = CanvasScrollView.laidOut(width: 1600, height: 1200, in: window)

    #expect(Self.isActualSize(view.magnification), "it opened at \(view.magnification)")
  }

  @Test
  func `an empty diagram opens at 100%, in the middle`() {
    let view = CanvasScrollView(
      scene: DiagramScene(shapes: [], connectors: [], notes: [], bounds: nil),
    )
    view.scrollerStyle = .overlay
    view.resize(to: CGSize(width: 800, height: 600))

    let miss = view.miss(across: .middle, down: .middle)
    #expect(view.drawing.frame.size == CGSize(width: 80, height: 80))
    #expect(Self.isActualSize(view.magnification), "it opened at \(view.magnification)")
    #expect(abs(miss.x) < 0.5 && abs(miss.y) < 0.5, "it is \(miss) from the middle")
  }

  @Test
  func `a drawing with no size at all opens at 100%`() {
    let view = CanvasScrollView(scene: GlideStage.scene(width: 330, height: 170))
    view.drawing.setFrameSize(.zero)

    view.resize(to: CGSize(width: 800, height: 600))

    #expect(Self.isActualSize(view.magnification), "it opened at \(view.magnification)")
  }

  @Test(
    arguments: [
      Placing(width: 330, height: 170, across: .middle, down: .middle),
      Placing(width: 799, height: 599, across: .middle, down: .middle),
      Placing(width: 800, height: 600, across: .middle, down: .middle),
      Placing(width: 801, height: 600, across: .start, down: .middle),
      Placing(width: 800, height: 601, across: .middle, down: .start),
      Placing(width: 801, height: 601, across: .start, down: .start),
      Placing(width: 1600, height: 300, across: .start, down: .middle),
      Placing(width: 300, height: 2400, across: .middle, down: .start),
      Placing(width: 1200, height: 700, across: .start, down: .start),
      Placing(width: 900, height: 2000, across: .start, down: .start),
      Placing(width: 1600, height: 1600, across: .start, down: .start),
      Placing(width: 16000, height: 12000, across: .start, down: .start),
    ],
  )
  func `a diagram opens in the middle on an axis it fits, else from its start`(
    opening: Placing,
  ) {
    let view = CanvasScrollView.laidOut(width: opening.width, height: opening.height)

    let miss = view.miss(across: opening.across, down: opening.down)
    #expect(Self.isActualSize(view.magnification), "it opened at \(view.magnification)")
    #expect(abs(miss.x) < 0.5, "its \(opening.across) is \(miss.x) points out across")
    #expect(abs(miss.y) < 0.5, "its \(opening.down) is \(miss.y) points out down")
  }

  @Test(
    arguments: [
      Placing(width: 330, height: 170, across: .middle, down: .middle),
      Placing(width: 759, height: 539, across: .middle, down: .middle),
      Placing(width: 761, height: 539, across: .start, down: .middle),
      Placing(width: 759, height: 541, across: .middle, down: .start),
      Placing(width: 800, height: 600, across: .start, down: .start),
      Placing(width: 1600, height: 300, across: .start, down: .middle),
      Placing(width: 300, height: 2400, across: .middle, down: .start),
      Placing(width: 1600, height: 1600, across: .start, down: .start),
    ],
  )
  func `a diagram opens at 100% in the room the window's bars leave`(opening: Placing) {
    let view = CanvasScrollView.laidOut(
      width: opening.width,
      height: opening.height,
      insets: Self.bars,
    )

    let miss = view.miss(across: opening.across, down: opening.down)
    #expect(Self.isActualSize(view.magnification), "it opened at \(view.magnification)")
    #expect(abs(miss.x) < 0.5, "its \(opening.across) is \(miss.x) points out across")
    #expect(abs(miss.y) < 0.5, "its \(opening.down) is \(miss.y) points out down")
  }

  @Test(
    arguments: [
      (330.0, 170.0),
      (1600.0, 600.0),
      (16000.0, 12000.0),
    ],
  )
  func `the zoom reads 100% as the canvas opens, and as its window changes size`(
    width: Double,
    height: Double,
  ) {
    let view = CanvasScrollView(scene: GlideStage.scene(width: width, height: height))
    let zoom = CanvasZoom()
    zoom.attach(to: view)
    view.resize(to: CGSize(width: 800, height: 600))
    #expect(Self.isActualSize(zoom.scale), "it reads \(zoom.scale) as it opens")

    view.resize(to: CGSize(width: 400, height: 300))

    #expect(Self.isActualSize(zoom.scale), "it reads \(zoom.scale) in a smaller window")
  }
}
