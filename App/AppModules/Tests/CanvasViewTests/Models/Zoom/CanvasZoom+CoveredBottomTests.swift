import AppKit
import CanvasRender
import CoreBehaviour
import CoreGeometry
import Testing
@testable import CanvasView

/// Zoom to Fit, the fitted view it leaves and Zoom to Selection keep what they show, margin
/// included, clear of the strip the window's floating bars cover along the bottom of the room.
@MainActor
struct CanvasZoomCoveredBottomTests {
  /// A canvas, the zoom that reads it, and its window.
  private struct Stage {
    let view: CanvasScrollView
    let zoom: CanvasZoom
    let window: NSWindow

    func resize(to size: CGSize) {
      window.setContentSize(size)
      view.setFrameSize(size)
      view.layoutSubtreeIfNeeded()
    }
  }

  /// How high the strip is, in points on screen.
  private static let covered: CGFloat = 60

  /// A drawing taller than wide, so its height sets the fitted zoom.
  private static let scene = GlideStage.scene(width: 1600, height: 2400)

  /// A canvas over the drawing in an 800 by 600 window that is never shown, with less motion,
  /// so every zoom goes there at once, and the strip covered.
  private static func stage() -> Stage {
    let view = CanvasScrollView(scene: scene)
    view.automaticallyAdjustsContentInsets = false
    view.contentInsets = NSEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)
    view.prefersLessMotion = {
      true
    }
    let window = NSWindow(
      contentRect: NSRect(x: 0, y: 0, width: 800, height: 600),
      styleMask: [.borderless],
      backing: .buffered,
      defer: true,
    )
    window.isReleasedWhenClosed = false
    window.contentView = view
    let zoom = CanvasZoom()
    zoom.attach(to: view)
    let stage = Stage(view: view, zoom: zoom, window: window)
    stage.resize(to: CGSize(width: 800, height: 600))
    view.coveredBottom = covered
    return stage
  }

  /// Whether the rectangle lies within what shows clear of a strip of the height, to within
  /// half a point on screen.
  private static func isClear(
    _ rect: Rect,
    of strip: CGFloat = covered,
    in view: CanvasScrollView,
  ) -> Bool {
    let shown = view.visibleArea
    let slack = 0.5 / view.magnification
    let bottom = shown.maxY - strip / view.magnification
    return rect.minY >= shown.minY - slack && rect.maxY <= bottom + slack
      && rect.minX >= shown.minX - slack && rect.maxX <= shown.maxX + slack
  }

  /// The drawing with its margin, in the scene's units.
  private static var drawing: Rect {
    let area = CanvasArea.rect(around: scene)
    return Rect(x: area.minX, y: area.minY, width: area.width, height: area.height)
  }

  @Test
  func `a Zoom to Fit leaves the whole drawing, margin included, above the strip`() {
    let stage = Self.stage()

    stage.zoom.zoomToFit()

    #expect(Self.isClear(Self.drawing, in: stage.view), "\(stage.view.visibleArea)")
    #expect(abs(stage.view.magnification - 540.0 / 2400) < 0.001)
    stage.window.close()
  }

  @Test
  func `a Zoom to Selection leaves the selection and its margin above the strip`() {
    let stage = Self.stage()
    let selection = Rect(x: 500, y: 1500, width: 100, height: 820)

    stage.zoom.zoom(toShow: selection)

    let withMargin = Rect(x: 460, y: 1460, width: 180, height: 900)
    #expect(Self.isClear(withMargin, in: stage.view), "\(stage.view.visibleArea)")
    #expect(abs(stage.view.magnification - 540.0 / 900) < 0.001)
    stage.window.close()
  }

  @Test(arguments: [CGSize(width: 700, height: 900), CGSize(width: 1200, height: 400)])
  func `a fitted drawing stays above the strip as the window changes size`(size: CGSize) {
    let stage = Self.stage()
    stage.zoom.zoomToFit()

    stage.resize(to: size)

    #expect(stage.view.following == .whole)
    #expect(Self.isClear(Self.drawing, in: stage.view), "\(stage.view.visibleArea)")
    stage.window.close()
  }

  @Test
  func `a fitted drawing fits again above a taller strip`() {
    let stage = Self.stage()
    stage.zoom.zoomToFit()

    stage.view.coveredBottom = 150

    #expect(Self.isClear(Self.drawing, of: 150, in: stage.view), "\(stage.view.visibleArea)")
    stage.window.close()
  }
}
