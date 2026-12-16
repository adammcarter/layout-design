import AppKit
import CoreBehaviour
import CoreGeometry
import Testing
@testable import CanvasView

@MainActor
struct CanvasZoomTests {
  /// The ways a zoom control changes the zoom that are the person's own doing.
  enum Move: CaseIterable {
    case zoomIn
    case zoomOut
    case actualSize

    @MainActor
    func make(on zoom: CanvasZoom) {
      switch self {
      case .zoomIn: zoom.zoomIn()
      case .zoomOut: zoom.zoomOut()
      case .actualSize: zoom.zoom(to: 1)
      }
    }
  }

  private static let window = CGSize(width: 800, height: 600)

  /// A canvas whose drawing, margin included, is the given size, with no zoom reading it.
  private static func view(
    width: Double,
    height: Double,
  ) -> CanvasScrollView {
    let scene = DiagramScene(
      shapes: [],
      connectors: [],
      notes: [],
      bounds: Rect(x: 0, y: 0, width: width - 80, height: height - 80),
    )
    return CanvasScrollView(scene: scene)
  }

  /// A canvas of the given drawing size, read by a zoom and laid out in a window-sized room.
  private static func canvas(
    width: Double,
    height: Double,
  ) -> (zoom: CanvasZoom, view: CanvasScrollView) {
    let view = view(width: width, height: height)
    let zoom = CanvasZoom()
    zoom.attach(to: view)
    resize(view, to: window)
    return (zoom, view)
  }

  private static func resize(
    _ view: CanvasScrollView,
    to size: CGSize,
  ) {
    view.setFrameSize(size)
    view.layoutSubtreeIfNeeded()
  }

  private static func isClose(
    _ value: CGFloat,
    _ expected: CGFloat,
  ) -> Bool {
    abs(value - expected) < 0.01
  }

  @Test
  func `a zoom with no canvas reads 100% and does nothing`() {
    let zoom = CanvasZoom()

    zoom.zoomIn()
    zoom.zoomOut()
    zoom.zoom(to: 2)
    zoom.zoomToFit()

    #expect(zoom.scale == 1)
    #expect(zoom.stop == 1)
  }

  @Test
  func `the zoom reads the canvas as it opens`() {
    let (zoom, _) = Self.canvas(width: 1600, height: 600)

    #expect(Self.isClose(zoom.scale, 1))
  }

  @Test
  func `a zoom given a canvas that is already open reads it at once`() {
    let view = Self.view(width: 1600, height: 600)
    Self.resize(view, to: Self.window)
    view.magnification = 0.5
    let zoom = CanvasZoom()

    zoom.attach(to: view)

    #expect(Self.isClose(zoom.scale, 0.5))
  }

  @Test
  func `the zoom follows a change it did not make, as a pinch is`() {
    let (zoom, view) = Self.canvas(width: 1600, height: 600)

    view.magnification = 2
    #expect(Self.isClose(zoom.scale, 2))

    view.setMagnification(0.3, centeredAt: CGPoint(x: 100, y: 100))
    #expect(Self.isClose(zoom.scale, 0.3))
  }

  @Test
  func `the zoom follows a fitted drawing as the window changes size`() {
    let (zoom, view) = Self.canvas(width: 1600, height: 600)
    zoom.zoomToFit()

    Self.resize(view, to: CGSize(width: 400, height: 600))

    #expect(Self.isClose(zoom.scale, 0.25))
  }

  @Test(
    arguments: [
      (0.1, 0.25),
      (0.5, 0.75),
      (0.62, 0.75),
      (1.0, 1.25),
      (3.0, 4.0),
    ],
  )
  func `zoom in goes to the next stop up`(
    start: Double,
    end: Double,
  ) {
    let (zoom, view) = Self.canvas(width: 1600, height: 600)
    view.magnification = start

    zoom.zoomIn()

    #expect(Self.isClose(view.magnification, end))
    #expect(Self.isClose(zoom.scale, end))
  }

  @Test(
    arguments: [
      (4.0, 3.0),
      (1.25, 1.0),
      (0.62, 0.5),
      (0.25, 0.1),
    ],
  )
  func `zoom out goes to the next stop down`(
    start: Double,
    end: Double,
  ) {
    let (zoom, view) = Self.canvas(width: 1600, height: 600)
    view.magnification = start

    zoom.zoomOut()

    #expect(Self.isClose(view.magnification, end))
    #expect(Self.isClose(zoom.scale, end))
  }

  @Test
  func `zoom in stops at 400% and says so`() {
    let (zoom, view) = Self.canvas(width: 1600, height: 600)
    view.magnification = 4

    #expect(!zoom.canZoomIn)
    #expect(zoom.canZoomOut)
    zoom.zoomIn()

    #expect(Self.isClose(view.magnification, 4))
  }

  @Test
  func `zoom out stops at 10% and says so`() {
    let (zoom, view) = Self.canvas(width: 1600, height: 600)
    view.magnification = 0.1

    #expect(!zoom.canZoomOut)
    #expect(zoom.canZoomIn)
    zoom.zoomOut()

    #expect(Self.isClose(view.magnification, 0.1))
  }

  @Test
  func `between the limits the zoom can go both ways`() {
    let (zoom, _) = Self.canvas(width: 1600, height: 600)

    #expect(zoom.canZoomIn)
    #expect(zoom.canZoomOut)
  }

  @Test(
    arguments: [
      (0.25, 1.0),
      (3.0, 1.0),
      (1.0, 0.33),
      (1.0, 2.0),
    ],
  )
  func `a zoom to an amount goes to that amount`(
    start: Double,
    amount: Double,
  ) {
    let (zoom, view) = Self.canvas(width: 1600, height: 600)
    view.magnification = start

    zoom.zoom(to: amount)

    #expect(Self.isClose(view.magnification, amount))
    #expect(Self.isClose(zoom.scale, amount))
  }

  @Test(
    arguments: [
      (9.0, 4.0),
      (0.01, 0.1),
    ],
  )
  func `a zoom to an amount past a limit stops at the limit`(
    amount: Double,
    limit: Double,
  ) {
    let (zoom, view) = Self.canvas(width: 1600, height: 600)

    zoom.zoom(to: amount)

    #expect(Self.isClose(view.magnification, limit))
    #expect(Self.isClose(zoom.scale, limit))
  }

  @Test
  func `the stops the controls offer run from 10% to 400%`() {
    #expect(CanvasZoom.stops == [0.1, 0.25, 0.5, 0.75, 1, 1.25, 1.5, 2, 3, 4])
  }

  @Test
  func `the zoom says which stop it is on, and none between two`() {
    let (zoom, view) = Self.canvas(width: 1600, height: 600)
    view.magnification = 0.5
    #expect(zoom.stop == 0.5)

    view.magnification = 2
    #expect(zoom.stop == 2)

    view.magnification = 0.62
    #expect(zoom.stop == nil)
  }

  @Test
  func `a canvas with no window zooms at once`() {
    let (zoom, view) = Self.canvas(width: 1600, height: 600)
    view.magnification = 0.5

    zoom.zoomIn()

    #expect(!view.isGliding)
    #expect(Self.isClose(view.magnification, 0.75))
  }

  @Test(arguments: Move.allCases)
  func `a zoom by the control holds the middle of the window still`(move: Move) {
    // Big enough that no stop either way brings an edge of the drawing into the window.
    let (zoom, view) = Self.canvas(width: 6400, height: 4800)
    view.magnification = 0.5
    view.drawing.scroll(CGPoint(x: 2000, y: 1500))
    let before = view.pointUnderMiddle

    move.make(on: zoom)

    let after = view.pointUnderMiddle
    #expect(!Self.isClose(view.magnification, 0.5))
    #expect(Self.isClose(after.x, before.x))
    #expect(Self.isClose(after.y, before.y))
  }

  @Test
  func `a zoom by the control holds the middle of the room the window's bars leave`() {
    let view = Self.view(width: 3200, height: 2400)
    view.automaticallyAdjustsContentInsets = false
    view.contentInsets = NSEdgeInsets(top: 60, left: 0, bottom: 0, right: 0)
    let zoom = CanvasZoom()
    zoom.attach(to: view)
    Self.resize(view, to: Self.window)
    view.magnification = 0.5
    view.drawing.scroll(CGPoint(x: 900, y: 500))
    let before = view.pointUnderMiddle

    zoom.zoomIn()

    let after = view.pointUnderMiddle
    #expect(Self.isClose(view.magnification, 0.75))
    #expect(Self.isClose(after.x, before.x))
    #expect(Self.isClose(after.y, before.y))
  }

  @Test(arguments: Move.allCases)
  func `after a zoom by the control the drawing no longer follows the window`(move: Move) {
    let (zoom, view) = Self.canvas(width: 1600, height: 600)
    zoom.zoomToFit()

    move.make(on: zoom)
    let chosen = view.magnification
    Self.resize(view, to: CGSize(width: 400, height: 600))

    #expect(!Self.isClose(chosen, 0.5))
    #expect(Self.isClose(view.magnification, chosen))
  }

  @Test
  func `zoom to fit shows the whole drawing again, in the middle`() {
    let (zoom, view) = Self.canvas(width: 1600, height: 600)
    zoom.zoomIn()
    zoom.zoomIn()
    view.drawing.scroll(CGPoint(x: 700, y: 100))

    zoom.zoomToFit()

    let shown = view.contentView.bounds
    #expect(Self.isClose(view.magnification, 0.5))
    #expect(Self.isClose(zoom.scale, 0.5))
    #expect(shown.insetBy(dx: -0.01, dy: -0.01).contains(view.drawing.frame))
    #expect(Self.isClose(shown.midX, view.drawing.frame.midX))
    #expect(Self.isClose(shown.midY, view.drawing.frame.midY))
  }

  @Test
  func `zoom to fit never goes above actual size`() {
    let (zoom, view) = Self.canvas(width: 330, height: 170)
    zoom.zoomIn()

    zoom.zoomToFit()

    #expect(Self.isClose(view.magnification, 1))
  }

  @Test
  func `after zoom to fit the drawing follows the window again`() {
    let (zoom, view) = Self.canvas(width: 1600, height: 600)
    zoom.zoomIn()

    zoom.zoomToFit()
    Self.resize(view, to: CGSize(width: 400, height: 600))

    #expect(Self.isClose(view.magnification, 0.25))
    #expect(Self.isClose(zoom.scale, 0.25))
  }

  @Test
  func `a zoom moved to another canvas reads and changes only that one`() {
    let (zoom, first) = Self.canvas(width: 1600, height: 600)
    let second = Self.view(width: 800, height: 2400)
    Self.resize(second, to: Self.window)
    second.magnification = 0.25

    zoom.attach(to: second)
    first.magnification = 3

    #expect(Self.isClose(zoom.scale, 0.25))
    zoom.zoomIn()
    #expect(Self.isClose(second.magnification, 0.5))
    #expect(Self.isClose(first.magnification, 3))
  }

  @Test
  func `a canvas given a second zoom keeps the first one's move from silencing it`() {
    let (first, view) = Self.canvas(width: 1600, height: 600)
    let second = CanvasZoom()
    second.attach(to: view)

    first.attach(to: Self.view(width: 330, height: 170))
    view.magnification = 2

    #expect(Self.isClose(second.scale, 2))
  }
}
