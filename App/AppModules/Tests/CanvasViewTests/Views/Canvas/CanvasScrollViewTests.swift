import AppKit
import CanvasRender
import CoreBehaviour
import CoreGeometry
import Testing
@testable import CanvasView

@MainActor
struct CanvasScrollViewTests {
  private static let window = CGSize(width: 800, height: 600)

  /// A scene whose canvas area, margin included, is the given size.
  private static func scene(area: CGSize) -> DiagramScene {
    DiagramScene(
      shapes: [],
      connectors: [],
      notes: [],
      bounds: Rect(x: 0, y: 0, width: area.width - 80, height: area.height - 80),
    )
  }

  /// A canvas of the given area, laid out in a window-sized room.
  private static func canvas(
    width: Double,
    height: Double,
    in room: CGSize = window,
  ) -> CanvasScrollView {
    let view = CanvasScrollView(scene: scene(area: CGSize(width: width, height: height)))
    resize(view, to: room)
    return view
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
  func `a pinch zooms between 10% and 400%, and idle scroll bars hide`() {
    let view = Self.canvas(width: 330, height: 170)
    // Bars that float over the drawing, whatever the Mac's own setting: both axes keep one.
    view.scrollerStyle = .overlay
    view.tile()

    #expect(view.allowsMagnification)
    #expect(view.minMagnification == 0.1)
    #expect(view.maxMagnification == 4)
    #expect(view.hasHorizontalScroller)
    #expect(view.hasVerticalScroller)
    #expect(view.autohidesScrollers)
  }

  @Test
  func `the drawing is as big as the scene's canvas area`() {
    let view = Self.canvas(width: 330, height: 170)

    #expect(view.documentView === view.drawing)
    #expect(view.drawing.frame.size == CGSize(width: 330, height: 170))
  }

  @Test(
    arguments: [
      (330.0, 170.0, 1.0),
      (800.0, 600.0, 1.0),
      (1600.0, 600.0, 0.5),
      (800.0, 2400.0, 0.25),
      (16000.0, 600.0, 0.1),
    ],
  )
  func `zoom to fit shows the whole drawing: at actual size if it fits, else down to the limit`(
    width: Double,
    height: Double,
    zoom: Double,
  ) {
    let view = Self.canvas(width: width, height: height)

    view.showWhole()

    #expect(Self.isClose(view.magnification, zoom))
  }

  @Test(
    arguments: [
      (330.0, 170.0),
      (800.0, 600.0),
      (1600.0, 600.0),
      (800.0, 2400.0),
    ],
  )
  func `zoom to fit puts the whole drawing in the middle of the window`(
    width: Double,
    height: Double,
  ) {
    let view = Self.canvas(width: width, height: height)

    view.showWhole()

    let shown = view.contentView.bounds
    #expect(Self.isClose(shown.midX, view.drawing.frame.midX))
    #expect(Self.isClose(shown.midY, view.drawing.frame.midY))
    #expect(shown.insetBy(dx: -0.01, dy: -0.01).contains(view.drawing.frame))
  }

  @Test
  func `zoom to fit on a drawing too big for the smallest zoom shows its left edge`() {
    let view = Self.canvas(width: 16000, height: 600)

    view.showWhole()

    let shown = view.contentView.bounds
    #expect(Self.isClose(shown.minX, 0))
    #expect(Self.isClose(shown.midY, view.drawing.frame.midY))
  }

  @Test(
    arguments: [
      NSScrollView.willStartLiveScrollNotification,
      NSScrollView.didLiveScrollNotification,
      NSScrollView.willStartLiveMagnifyNotification,
    ],
  )
  func `after zoom to fit the drawing stays whole as the window changes, until a pan or zoom`(
    signal: Notification.Name,
  ) {
    let view = Self.canvas(width: 1600, height: 600)
    view.showWhole()

    Self.resize(view, to: CGSize(width: 400, height: 600))
    #expect(Self.isClose(view.magnification, 0.25))

    NotificationCenter.default.post(name: signal, object: view)
    Self.resize(view, to: Self.window)
    #expect(Self.isClose(view.magnification, 0.25))
  }

  @Test
  func `another canvas being panned does not stop this one following its window`() {
    let view = Self.canvas(width: 1600, height: 600)
    let other = Self.canvas(width: 1600, height: 600)
    view.showWhole()

    NotificationCenter.default.post(
      name: NSScrollView.willStartLiveScrollNotification,
      object: other,
    )
    Self.resize(view, to: CGSize(width: 400, height: 600))

    #expect(Self.isClose(view.magnification, 0.25))
  }

  @Test
  func `a layout pass with no change of size leaves the zoom alone`() {
    let view = Self.canvas(width: 1600, height: 600)

    view.magnification = 2
    view.needsLayout = true
    view.layoutSubtreeIfNeeded()
    view.layout()
    view.setFrameSize(Self.window)

    #expect(Self.isClose(view.magnification, 2))
  }

  @Test(arguments: [true, false])
  func `after zoom to fit a drawing that changes size is shown whole, unless the person moved`(
    hasMoved: Bool,
  ) {
    let view = Self.canvas(width: 800, height: 600)
    view.showWhole()
    if hasMoved {
      NotificationCenter.default.post(
        name: NSScrollView.willStartLiveMagnifyNotification,
        object: view,
      )
    }

    view.scene = Self.scene(area: CGSize(width: 1600, height: 600))
    view.layoutSubtreeIfNeeded()

    #expect(view.drawing.frame.size == CGSize(width: 1600, height: 600))
    #expect(Self.isClose(view.magnification, hasMoved ? 1 : 0.5))
  }

  @Test
  func `with scroll bars always shown, zoom to fit shows the drawing with no scroll bar`() {
    let view = CanvasScrollView(scene: Self.scene(area: CGSize(width: 940, height: 735)))
    view.scrollerStyle = .legacy
    view.tile()
    Self.resize(view, to: CGSize(width: 900, height: 417))

    view.showWhole()

    let shown = view.contentView.bounds
    #expect(shown.insetBy(dx: -0.01, dy: -0.01).contains(view.drawing.frame))
    #expect(!view.hasHorizontalScroller)
    #expect(!view.hasVerticalScroller)
  }

  @Test
  func `a small drawing stays where it is when the window grows after the person moved it`() {
    let view = Self.canvas(width: 330, height: 170)
    NotificationCenter.default.post(
      name: NSScrollView.willStartLiveMagnifyNotification,
      object: view,
    )
    let before = view.contentView.bounds.origin

    Self.resize(view, to: CGSize(width: 1000, height: 700))

    let shown = view.contentView.bounds
    #expect(Self.isClose(view.magnification, 1))
    #expect(Self.isClose(shown.minX, before.x))
    #expect(Self.isClose(shown.minY, before.y))
  }

  @Test
  func `a pan stops where only a strip of the drawing is left in the room`() {
    let view = Self.canvas(width: 1600, height: 1200)
    // Bars that take no room, whatever the Mac's own setting: the room is the whole window.
    view.scrollerStyle = .overlay
    view.tile()
    NotificationCenter.default.post(
      name: NSScrollView.willStartLiveMagnifyNotification,
      object: view,
    )
    view.magnification = 1

    view.drawing.scroll(CGPoint(x: 5000, y: 5000))
    let farCorner = view.contentView.bounds
    view.drawing.scroll(CGPoint(x: -5000, y: -5000))
    let nearCorner = view.contentView.bounds

    // The room is the 800 by 600 window: 120 of the drawing's 1600 by 1200 is left in it.
    #expect(Self.isClose(farCorner.minX, 1480))
    #expect(Self.isClose(farCorner.minY, 1080))
    #expect(Self.isClose(nearCorner.minX, -680))
    #expect(Self.isClose(nearCorner.minY, -480))
  }

  @Test
  func `zoom to fit fits the drawing to, and centres it in, the room the window's bars leave`() {
    let view = CanvasScrollView(scene: Self.scene(area: Self.window))
    view.automaticallyAdjustsContentInsets = false
    view.contentInsets = NSEdgeInsets(top: 60, left: 0, bottom: 0, right: 0)
    Self.resize(view, to: Self.window)

    view.showWhole()

    let shown = view.contentView.bounds
    #expect(Self.isClose(view.magnification, 0.9))
    #expect(Self.isClose(shown.minY, -60 / 0.9))
    #expect(Self.isClose(shown.midX, view.drawing.frame.midX))
  }

  @Test(
    arguments: [
      (1600.0, 600.0, 0.5),
      (3200.0, 600.0, 0.25),
      (800.0, 2400.0, 0.225),
    ],
  )
  func `a drawing fitted below actual size sits in the middle of the room the bars leave`(
    width: Double,
    height: Double,
    zoom: Double,
  ) {
    let view = CanvasScrollView(scene: Self.scene(area: CGSize(width: width, height: height)))
    view.automaticallyAdjustsContentInsets = false
    view.contentInsets = NSEdgeInsets(top: 60, left: 0, bottom: 0, right: 0)
    Self.resize(view, to: Self.window)

    view.showWhole()

    // The room is 800 by 540 and starts 60 down: its middle is 400 across and 330 down.
    let shown = view.contentView.bounds
    let across = (view.drawing.frame.midX - shown.minX) * view.magnification
    let down = (view.drawing.frame.midY - shown.minY) * view.magnification
    #expect(Self.isClose(view.magnification, zoom))
    #expect(abs(across - 400) < 1, "the middle is \(across) across")
    #expect(abs(down - 330) < 1, "the middle is \(down) down")
  }

  @Test(
    arguments: [
      (NSAppearance.Name.aqua, CanvasAppearance.light),
      (.darkAqua, .dark),
    ],
  )
  func `the room around the drawing is the canvas colour`(
    name: NSAppearance.Name,
    appearance: CanvasAppearance,
  ) throws {
    let view = Self.canvas(width: 330, height: 170)
    var resolved: NSColor?
    try #require(NSAppearance(named: name)).performAsCurrentDrawingAppearance {
      resolved = view.backgroundColor.usingColorSpace(.sRGB)
    }

    let drawn = try #require(resolved)
    let expected = try #require(
      NSColor(cgColor: ScenePainter(appearance: appearance).canvasColor)?.usingColorSpace(.sRGB),
    )
    #expect(view.drawsBackground)
    #expect(abs(drawn.redComponent - expected.redComponent) < 0.01)
    #expect(abs(drawn.blueComponent - expected.blueComponent) < 0.01)
  }

  @Test(arguments: [1.0, 0.5, 0.25, 0.1] as [CGFloat])
  func `a small drawing sits in the middle of the room the window's bars leave, at every zoom`(
    zoom: CGFloat,
  ) {
    let view = Self.canvas(width: 330, height: 170)
    view.automaticallyAdjustsContentInsets = false
    view.contentInsets = NSEdgeInsets(top: 60, left: 40, bottom: 20, right: 0)

    view.zoom(to: zoom)

    // The middle of the drawing, in the view's own points from its top-left corner. The room
    // the bars leave is 760 by 520 and starts 40 across and 60 down.
    let shown = view.contentView.bounds
    let middle = CGPoint(
      x: (view.drawing.frame.midX - shown.minX) * zoom,
      y: (view.drawing.frame.midY - shown.minY) * zoom,
    )
    #expect(abs(middle.x - 420) < 1, "the middle is \(middle.x) across")
    #expect(abs(middle.y - 320) < 1, "the middle is \(middle.y) down")
  }

  @Test
  func `a drawing with no size is shown at actual size`() {
    #expect(CanvasScrollView.fittingMagnification(of: .zero, in: Self.window) == 1)
  }
}
