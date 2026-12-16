import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// A reveal keeps what it shows clear of the strip the window's floating bars cover along the
/// bottom of the room: what lies only under that strip is out of view.
@MainActor
struct CanvasRevealClearanceTests {
  /// How high the strip is, in points on screen.
  private static let covered: CGFloat = 60

  private static let boxes: [String: Point] = [
    "a": Point(x: 0, y: 0),
    "b": Point(x: 300, y: 0),
    "c": Point(x: 0, y: 200),
  ]

  /// A canvas over the boxes in an 800 by 600 window that is never shown, with less motion, so
  /// a reveal goes there at once, the view the person's and the bottom strip covered.
  /// A canvas, the zoom that reads it, and its window.
  private struct Stage {
    let view: CanvasScrollView
    let zoom: CanvasZoom
    let window: NSWindow
  }

  private static func canvas() throws -> Stage {
    let size = CGSize(width: 800, height: 600)
    let view = try CanvasScrollView(
      scene: DiagramScene(diagram: DragStage.boxes(boxes), measurer: CoreTextMeasurer()),
    )
    view.automaticallyAdjustsContentInsets = false
    view.contentInsets = NSEdgeInsets(top: 0, left: 0, bottom: 0, right: 0)
    view.prefersLessMotion = {
      true
    }
    let window = NSWindow(
      contentRect: NSRect(origin: .zero, size: size),
      styleMask: [.borderless],
      backing: .buffered,
      defer: true,
    )
    window.isReleasedWhenClosed = false
    window.contentView = view
    let zoom = CanvasZoom()
    zoom.attach(to: view)
    window.setContentSize(size)
    view.setFrameSize(size)
    view.layoutSubtreeIfNeeded()
    view.following = .person
    view.coveredBottom = covered
    return Stage(view: view, zoom: zoom, window: window)
  }

  /// Hands the canvas the boxes with `new` added at the point, with the change from outside
  /// that added it. The scene handed over.
  @discardableResult
  private static func land(
    at point: Point,
    on view: CanvasScrollView,
  ) throws -> DiagramScene {
    var places = boxes
    places["new"] = point
    return try view.land(from: DragStage.boxes(boxes), to: DragStage.boxes(places), number: 1)
  }

  private static func frame(in scene: DiagramScene) throws -> Rect {
    try #require(scene.shapes.first { $0.id.rawValue == "new" }).frame
  }

  /// The bottom of what shows clear of the strip, in the scene's units.
  private static func clearBottom(of view: CanvasScrollView) -> Double {
    view.visibleArea.maxY - covered / view.magnification
  }

  @Test
  func `an added box below the view ends fully above the strip the floating bars cover`(
  ) throws {
    let stage = try Self.canvas()
    let (view, window) = (stage.view, stage.window)

    let scene = try Self.land(at: Point(x: 0, y: 900), on: view)

    let box = try Self.frame(in: scene)
    #expect(
      box.maxY + CanvasArea.margin <= Self.clearBottom(of: view) + 1,
      "\(box) under \(view.visibleArea)",
    )
    #expect(box.minY >= view.visibleArea.minY)
    window.close()
  }

  @Test
  func `a box that lies only under the strip is out of view, and is brought above it`(
  ) throws {
    let stage = try Self.canvas()
    let (view, window) = (stage.view, stage.window)
    let before = view.visibleArea
    let point = Point(x: 0, y: before.maxY - 50)
    var places = Self.boxes
    places["new"] = point
    let box = try Self.frame(
      in: DiagramScene(diagram: DragStage.boxes(places), measurer: CoreTextMeasurer()),
    )
    try #require(box.minY > Self.clearBottom(of: view) && box.maxY < view.visibleArea.maxY)

    try Self.land(at: point, on: view)

    #expect(
      box.maxY + CanvasArea.margin <= Self.clearBottom(of: view) + 1,
      "\(box) under \(view.visibleArea)",
    )
    window.close()
  }
}
