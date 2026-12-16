import AppKit
import CanvasRender
import CoreBehaviour
import CoreGeometry
import Testing
@testable import CanvasView

/// When the diagram is read again after a change to its file, the canvas is handed a new scene.
/// Once the person has panned or zoomed, it keeps the zoom, and every point of the drawing
/// stays where it was on screen, even when the drawing grows to the left or upwards.
@MainActor
struct CanvasReloadTests {
  /// A drawing of the given size, margin included, that starts the given way left and up of
  /// the scene's origin.
  struct Reload: CustomTestStringConvertible {
    let width: Double
    let height: Double
    let left: Double
    let upward: Double

    var testDescription: String {
      "\(Int(width)) by \(Int(height)), from \(Int(left)) left and \(Int(upward)) up"
    }

    var scene: DiagramScene {
      DiagramScene(
        shapes: [],
        connectors: [],
        notes: [],
        bounds: Rect(x: -left, y: -upward, width: width - 80, height: height - 80),
      )
    }
  }

  /// Where the scene point is on the canvas, through AppKit's own conversion.
  private static func shown(
    _ point: Point,
    on view: CanvasScrollView,
  ) -> CGPoint {
    let area = CanvasArea.rect(around: view.scene)
    return view.drawing.convert(
      CGPoint(x: point.x - area.minX, y: point.y - area.minY),
      to: view,
    )
  }

  @Test(
    arguments: [
      Reload(width: 1600, height: 1200, left: 0, upward: 0),
      Reload(width: 2400, height: 1800, left: 0, upward: 0),
      Reload(width: 1601, height: 1200, left: 0, upward: 0),
      Reload(width: 1900, height: 1450, left: 300, upward: 250),
      Reload(width: 1600, height: 1200, left: 75.5, upward: 0),
    ],
  )
  func `after the person pans and zooms, a new scene keeps the zoom and every point in place`(
    reload: Reload,
  ) {
    let view = CanvasScrollView.laidOut(width: 1600, height: 1200)
    NotificationCenter.default.post(
      name: NSScrollView.willStartLiveMagnifyNotification,
      object: view,
    )
    view.magnification = 1.5
    view.contentView.scroll(to: CGPoint(x: 300, y: 200))
    view.reflectScrolledClipView(view.contentView)
    let held = Point(x: 500, y: 400)
    let before = Self.shown(held, on: view)

    view.scene = reload.scene
    view.layoutSubtreeIfNeeded()

    let after = Self.shown(held, on: view)
    #expect(abs(view.magnification - 1.5) < 0.0001, "it is at \(view.magnification)")
    #expect(abs(after.x - before.x) < 0.01, "it went from \(before.x) to \(after.x) across")
    #expect(abs(after.y - before.y) < 0.01, "it went from \(before.y) to \(after.y) down")
  }

  @Test
  func `a pan or a zoom between two new scenes is kept, and the second scene holds from there`() {
    let view = CanvasScrollView.laidOut(width: 1600, height: 1200)
    NotificationCenter.default.post(
      name: NSScrollView.willStartLiveMagnifyNotification,
      object: view,
    )
    view.scene = Reload(width: 1700, height: 1200, left: 100, upward: 0).scene
    view.magnification = 1.5
    view.contentView.scroll(to: CGPoint(x: 300, y: 200))
    view.reflectScrolledClipView(view.contentView)
    let held = Point(x: 500, y: 400)
    let before = Self.shown(held, on: view)

    view.scene = Reload(width: 1900, height: 1450, left: 300, upward: 250).scene
    view.layoutSubtreeIfNeeded()

    let after = Self.shown(held, on: view)
    #expect(abs(after.x - before.x) < 0.01, "it went from \(before.x) to \(after.x) across")
    #expect(abs(after.y - before.y) < 0.01, "it went from \(before.y) to \(after.y) down")
  }
}
