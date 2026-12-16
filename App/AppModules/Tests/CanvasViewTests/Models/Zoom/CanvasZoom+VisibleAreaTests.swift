import AppKit
import CanvasRender
import CoreBehaviour
import CoreGeometry
import Testing
@testable import CanvasView

/// The zoom tells what part of the scene the window shows: the room the window's bars leave,
/// in the scene's units, however the canvas is zoomed and panned.
@MainActor
struct CanvasZoomVisibleAreaTests {
  /// A way the canvas is shown.
  struct View: CustomTestStringConvertible, Sendable {
    let drawing: CGSize
    let zoom: CGFloat
    let pan: CGPoint?
    let topInset: CGFloat

    var testDescription: String {
      "a drawing \(Int(drawing.width)) by \(Int(drawing.height)) at \(Int(zoom * 100))%"
        + (pan.map { pan in
          ", panned to \(pan)"
        } ?? "") + (topInset > 0 ? ", under a title bar" : "")
    }
  }

  nonisolated static let views = [
    View(drawing: CGSize(width: 1600, height: 1200), zoom: 1, pan: nil, topInset: 0),
    View(drawing: CGSize(width: 1600, height: 1200), zoom: 0.5, pan: nil, topInset: 0),
    View(drawing: CGSize(width: 1600, height: 1200), zoom: 2, pan: nil, topInset: 0),
    View(
      drawing: CGSize(width: 1600, height: 1200),
      zoom: 1,
      pan: CGPoint(x: 310, y: 170),
      topInset: 0,
    ),
    View(
      drawing: CGSize(width: 1600, height: 1200),
      zoom: 2,
      pan: CGPoint(x: 250, y: 90),
      topInset: 52,
    ),
    View(drawing: CGSize(width: 1600, height: 1200), zoom: 1, pan: nil, topInset: 52),
    View(drawing: CGSize(width: 300, height: 200), zoom: 1, pan: nil, topInset: 52),
  ]

  /// The scene point under a point of the canvas measured from its top-left corner, through
  /// AppKit's own conversion.
  static func scenePoint(
    at point: CGPoint,
    of canvas: CanvasScrollView,
  ) -> Point {
    let inCanvas = CGPoint(
      x: point.x,
      y: canvas.isFlipped ? point.y : canvas.bounds.height - point.y,
    )
    let inDrawing = canvas.drawing.convert(inCanvas, from: canvas)
    return CanvasArea.scenePoint(at: inDrawing, in: canvas.scene)
  }

  @Test(arguments: views)
  func `the visible area is the part of the scene in the room the window's bars leave`(view: View) {
    let canvas = CanvasScrollView.laidOut(
      scene: GlideStage.scene(width: view.drawing.width, height: view.drawing.height),
      insets: NSEdgeInsets(top: view.topInset, left: 0, bottom: 0, right: 0),
    )
    let zoom = CanvasZoom()
    zoom.attach(to: canvas)
    canvas.magnification = view.zoom
    if let pan = view.pan {
      canvas.drawing.scroll(pan)
    }

    let corner = Self.scenePoint(at: CGPoint(x: 0, y: view.topInset), of: canvas)
    let far = Self.scenePoint(
      at: CGPoint(x: canvas.bounds.width, y: canvas.bounds.height),
      of: canvas,
    )
    let area = zoom.visibleArea
    #expect(
      abs((area?.minX ?? .nan) - corner.x) < 0.01,
      "\(String(describing: area)) from \(corner)",
    )
    #expect(
      abs((area?.minY ?? .nan) - corner.y) < 0.01,
      "\(String(describing: area)) from \(corner)",
    )
    #expect(abs((area?.maxX ?? .nan) - far.x) < 0.01, "\(String(describing: area)) to \(far)")
    #expect(abs((area?.maxY ?? .nan) - far.y) < 0.01, "\(String(describing: area)) to \(far)")
  }

  @Test
  func `a zoom with no canvas knows no visible area`() {
    #expect(CanvasZoom().visibleArea == nil)
  }
}
