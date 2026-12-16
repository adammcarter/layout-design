import AppKit
import CanvasRender
import CoreBehaviour
import CoreGeometry
import Testing
@testable import CanvasView

/// While an arrow is armed from outside the canvas, the canvas tells the pointer's moves with no
/// button held, and Escape calls it off; at any other time it does neither.
@MainActor
struct CanvasScrollViewArmedLinkTests {
  /// A move of the pointer with no button held at a point of the canvas, measured from its
  /// top-left corner.
  private static func move(
    to point: CGPoint,
    on canvas: CanvasScrollView,
  ) throws -> NSEvent {
    let inView = CGPoint(x: point.x, y: canvas.isFlipped ? point.y : canvas.bounds.height - point.y)
    return try #require(
      NSEvent.mouseEvent(
        with: .mouseMoved,
        location: canvas.convert(inView, to: nil),
        modifierFlags: [],
        timestamp: 0,
        windowNumber: 0,
        context: nil,
        eventNumber: 0,
        clickCount: 0,
        pressure: 0,
      ),
    )
  }

  /// A canvas zoomed to 200% and panned, under a title bar.
  private static func canvas() -> CanvasScrollView {
    let canvas = CanvasScrollView.laidOut(
      scene: DiagramScene(
        shapes: [],
        connectors: [],
        notes: [],
        bounds: Rect(x: 37, y: -23, width: 2000, height: 1500),
      ),
      insets: NSEdgeInsets(top: 28, left: 0, bottom: 0, right: 0),
    )
    canvas.magnification = 2
    canvas.contentView.scroll(to: CGPoint(x: 610, y: 455))
    canvas.reflectScrolledClipView(canvas.contentView)
    return canvas
  }

  /// The canvas's own area that has the window send it the pointer's moves for an armed
  /// arrow, among the canvas's areas; none when it has none there.
  private static func armedTracking(on canvas: CanvasScrollView) -> NSTrackingArea? {
    canvas.trackingAreas.first { $0 === canvas.armedTracking }
  }

  @Test(arguments: [CGPoint(x: 400, y: 300), CGPoint(x: 5, y: 590)])
  func `armed, a move with no button held reaches the pointer handler at the scene point`(
    point: CGPoint,
  ) throws {
    let canvas = Self.canvas()
    var inputs: [PointerInput] = []
    canvas.onPointer = { input in
      inputs.append(input)
    }
    canvas.onCancelLink = {
      // Armed.
    }

    try canvas.mouseMoved(with: Self.move(to: point, on: canvas))

    let shown = canvas.contentView.bounds
    let expected = Point(
      x: shown.minX + point.x / 2 + 37 - 40,
      y: shown.minY + point.y / 2 - 23 - 40,
    )
    try #require(inputs.count == 1)
    guard case let .moved(movedTo) = inputs[0] else {
      Issue.record("\(inputs[0]) is not a move")
      return
    }

    #expect(abs(movedTo.x - expected.x) < 1e-6 && abs(movedTo.y - expected.y) < 1e-6)
  }

  @Test
  func `with nothing armed, a move with no button held tells nothing`() throws {
    let canvas = Self.canvas()
    var inputs: [PointerInput] = []
    canvas.onPointer = { input in
      inputs.append(input)
    }

    try canvas.mouseMoved(with: Self.move(to: CGPoint(x: 400, y: 300), on: canvas))
    canvas.onCancelLink = {
      // Armed, then not.
    }
    canvas.onCancelLink = nil
    try canvas.mouseMoved(with: Self.move(to: CGPoint(x: 400, y: 300), on: canvas))

    #expect(inputs.isEmpty)
  }

  @Test
  func `the window sends the canvas the pointer's moves only while an arrow is armed`() throws {
    let canvas = Self.canvas()
    let before = canvas.trackingAreas.count
    let unarmed = Self.armedTracking(on: canvas)

    canvas.onCancelLink = {
      // Armed.
    }
    let armed = Self.armedTracking(on: canvas)
    let whileArmed = canvas.trackingAreas.count
    canvas.onCancelLink = {
      // Still armed, by a new handler.
    }
    let rearmed = canvas.trackingAreas.count
    canvas.onCancelLink = nil

    #expect(unarmed == nil)
    let area = try #require(armed)
    #expect(area.options.contains(.mouseMoved))
    #expect(area.options.contains(.inVisibleRect))
    #expect(area.owner === canvas)
    #expect(whileArmed == before + 1)
    #expect(rearmed == before + 1)
    #expect(Self.armedTracking(on: canvas) == nil)
    #expect(!canvas.trackingAreas.contains { $0 === area })
    #expect(canvas.trackingAreas.count == before)
  }

  @Test
  func `armed, Escape calls it off once and goes no further`() throws {
    let stage = try FocusStage()
    stage.editing.choosable = Set(CanvasCommand.allCases)
    var cancelled = 0
    stage.canvas.onCancelLink = {
      cancelled += 1
    }
    let escape = FocusStage.Key(name: "escape", characters: "\u{1B}", code: 53, modifiers: [])

    try stage.canvas.keyDown(with: stage.event(escape))

    #expect(cancelled == 1)
    #expect(stage.container.keys.isEmpty)
    #expect(stage.editing.performed.isEmpty)
  }

  @Test(arguments: FocusStage.Key.others.filter { $0.name != "escape" })
  func `armed, every other key still goes on to the next responder untouched`(
    key: FocusStage.Key,
  ) throws {
    let stage = try FocusStage()
    stage.editing.choosable = Set(CanvasCommand.allCases)
    var cancelled = 0
    stage.canvas.onCancelLink = {
      cancelled += 1
    }
    let event = try stage.event(key)

    stage.canvas.keyDown(with: event)

    #expect(cancelled == 0)
    #expect(stage.container.keys == [event])
  }

  @Test
  func `once the arrow is no longer armed, Escape goes on to the next responder again`() throws {
    let stage = try FocusStage()
    var cancelled = 0
    stage.canvas.onCancelLink = {
      cancelled += 1
    }
    stage.canvas.onCancelLink = nil
    let escape = try stage.event(
      FocusStage.Key(name: "escape", characters: "\u{1B}", code: 53, modifiers: []),
    )

    stage.canvas.keyDown(with: escape)

    #expect(cancelled == 0)
    #expect(stage.container.keys == [escape])
  }
}
