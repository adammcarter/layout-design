import AppKit
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

@MainActor
struct CanvasScrollViewPointerTests {
  /// How the canvas shows its drawing when the person clicks.
  enum View: CaseIterable, CustomTestStringConvertible {
    /// A big drawing, zoomed in to 200% and panned into its middle, under a title bar.
    case pannedAndZoomed
    /// A drawing smaller than the window, at rest in the middle of it.
    case centred
    /// A drawing smaller than the window, zoomed out to 50% about the middle.
    case centredZoomedOut

    var testDescription: String {
      switch self {
      case .pannedAndZoomed: "panned and zoomed in"
      case .centred: "smaller than the window, centred"
      case .centredZoomedOut: "smaller than the window, zoomed out"
      }
    }
  }

  /// A scene whose bounds start away from the origin, unevenly on the two axes.
  private static func scene(
    width: Double,
    height: Double,
  ) -> DiagramScene {
    DiagramScene(
      shapes: [],
      connectors: [],
      notes: [],
      bounds: Rect(x: 37, y: -23, width: width, height: height),
    )
  }

  private static func canvas(_ view: View) -> CanvasScrollView {
    switch view {
    case .pannedAndZoomed:
      let canvas = CanvasScrollView.laidOut(
        scene: scene(width: 2000, height: 1500),
        insets: NSEdgeInsets(top: 28, left: 0, bottom: 0, right: 0),
      )
      canvas.magnification = 2
      canvas.contentView.scroll(to: CGPoint(x: 610, y: 455))
      canvas.reflectScrolledClipView(canvas.contentView)
      return canvas
    case .centred:
      return CanvasScrollView.laidOut(scene: scene(width: 300, height: 200))
    case .centredZoomedOut:
      let canvas = CanvasScrollView.laidOut(scene: scene(width: 300, height: 200))
      canvas.zoom(to: 0.5)
      return canvas
    }
  }

  /// A left, right or other button event at a point of the canvas, measured in points from
  /// its top-left corner.
  private static func event(
    _ type: NSEvent.EventType,
    at point: CGPoint,
    on canvas: CanvasScrollView,
    modifiers: NSEvent.ModifierFlags = [],
    clickCount: Int = 1,
  ) throws -> NSEvent {
    let inView = CGPoint(
      x: point.x,
      y: canvas.isFlipped ? point.y : canvas.bounds.height - point.y,
    )
    return try #require(
      NSEvent.mouseEvent(
        with: type,
        location: canvas.convert(inView, to: nil),
        modifierFlags: modifiers,
        timestamp: 0,
        windowNumber: 0,
        context: nil,
        eventNumber: 0,
        clickCount: clickCount,
        pressure: 1,
      ),
    )
  }

  /// The scene point under a point of the canvas, measured from its top-left corner: worked
  /// out here from what the clip view shows, apart from the canvas's own sum.
  private static func scenePoint(
    under point: CGPoint,
    of canvas: CanvasScrollView,
  ) -> Point {
    let shown = canvas.contentView.bounds
    let bounds = canvas.scene.bounds ?? Rect(x: 0, y: 0, width: 0, height: 0)
    return Point(
      x: shown.minX + point.x / canvas.magnification + bounds.minX - 40,
      y: shown.minY + point.y / canvas.magnification + bounds.minY - 40,
    )
  }

  /// Whether two points are the same within a millionth.
  private static func isClose(
    _ point: Point,
    to other: Point,
  ) -> Bool {
    abs(point.x - other.x) < 1e-6 && abs(point.y - other.y) < 1e-6
  }

  @Test(
    arguments: View.allCases,
    [CGPoint(x: 400, y: 300), CGPoint(x: 130, y: 90), CGPoint(x: 5, y: 590)],
  )
  func `a click reaches the scene point under it, however the drawing is shown`(
    view: View,
    point: CGPoint,
  ) throws {
    let canvas = Self.canvas(view)
    var inputs: [PointerInput] = []
    canvas.onPointer = { input in
      inputs.append(input)
    }

    try canvas.mouseDown(with: Self.event(.leftMouseDown, at: point, on: canvas))

    let input = try #require(inputs.first)
    guard case let .pressed(pressedAt, slop, extending) = input else {
      Issue.record("\(input) is not a press")
      return
    }

    let expected = Self.scenePoint(under: point, of: canvas)
    #expect(inputs.count == 1)
    #expect(Self.isClose(pressedAt, to: expected), "\(pressedAt) is not \(expected)")
    #expect(abs(slop - 3 / canvas.magnification) < 1e-9)
    #expect(!extending)
  }

  @Test(arguments: [true, false])
  func `a click on the drawing or on the room past it reaches the canvas`(
    isOnDrawing: Bool,
  ) throws {
    let canvas = Self.canvas(.centred)
    var inputs: [PointerInput] = []
    canvas.onPointer = { input in
      inputs.append(input)
    }
    let point = isOnDrawing ? CGPoint(x: 400, y: 300) : CGPoint(x: 5, y: 5)
    let event = try Self.event(.leftMouseDown, at: point, on: canvas)
    let target: NSView = isOnDrawing ? canvas.drawing : canvas.contentView
    #expect(canvas.hitTest(canvas.convert(event.locationInWindow, from: nil)) === target)

    target.mouseDown(with: event)

    #expect(inputs.count == 1)
  }

  @Test
  func `a click with Shift extends the selection`() throws {
    let canvas = Self.canvas(.centred)
    var inputs: [PointerInput] = []
    canvas.onPointer = { input in
      inputs.append(input)
    }

    try canvas.mouseDown(
      with: Self.event(.leftMouseDown, at: CGPoint(x: 400, y: 300), on: canvas, modifiers: .shift),
    )

    let input = try #require(inputs.first)
    guard case let .pressed(_, _, extending) = input else {
      Issue.record("\(input) is not a press")
      return
    }

    #expect(extending)
  }

  @Test(arguments: View.allCases)
  func `a drag and a release reach the scene point under them, and move nothing`(
    view: View,
  ) throws {
    let canvas = Self.canvas(view)
    let shown = canvas.contentView.bounds
    var inputs: [PointerInput] = []
    canvas.onPointer = { input in
      inputs.append(input)
    }
    let dragged = CGPoint(x: 300, y: 200)
    let released = CGPoint(x: 250, y: 180)

    try canvas.mouseDown(with: Self.event(.leftMouseDown, at: CGPoint(x: 400, y: 300), on: canvas))
    try canvas.mouseDragged(with: Self.event(.leftMouseDragged, at: dragged, on: canvas))
    try canvas.mouseUp(with: Self.event(.leftMouseUp, at: released, on: canvas))

    try #require(inputs.count == 3)
    guard case let .moved(movedTo) = inputs[1], case let .released(releasedAt) = inputs[2] else {
      Issue.record("\(inputs) is not a press, a move and a release")
      return
    }

    #expect(Self.isClose(movedTo, to: Self.scenePoint(under: dragged, of: canvas)))
    #expect(Self.isClose(releasedAt, to: Self.scenePoint(under: released, of: canvas)))
    #expect(canvas.contentView.bounds == shown)
  }

  /// What each input is, by name.
  private static func kinds(_ inputs: [PointerInput]) -> [String] {
    inputs.map { input in
      switch input {
      case .pressed: "pressed"
      case .moved: "moved"
      case .released: "released"
      case .doubleClicked: "doubleClicked"
      }
    }
  }

  @Test(arguments: View.allCases)
  func `a double-click is sent after the first click's press and release, at the point under it`(
    view: View,
  ) throws {
    let canvas = Self.canvas(view)
    var inputs: [PointerInput] = []
    canvas.onPointer = { input in
      inputs.append(input)
    }
    let point = CGPoint(x: 400, y: 300)

    for count in 1 ... 2 {
      try canvas.mouseDown(with: Self.event(
        .leftMouseDown,
        at: point,
        on: canvas,
        clickCount: count,
      ))
      try canvas.mouseUp(with: Self.event(.leftMouseUp, at: point, on: canvas, clickCount: count))
    }

    #expect(Self.kinds(inputs) == ["pressed", "released", "doubleClicked", "released"])
    guard case let .doubleClicked(clickedAt, slop) = inputs[2] else {
      Issue.record("\(inputs[2]) is not a double-click")
      return
    }

    let expected = Self.scenePoint(under: point, of: canvas)
    #expect(Self.isClose(clickedAt, to: expected), "\(clickedAt) is not \(expected)")
    #expect(abs(slop - 3 / canvas.magnification) < 1e-9)
  }

  @Test
  func `a triple-click sends no second double-click and no press`() throws {
    let canvas = Self.canvas(.centred)
    var inputs: [PointerInput] = []
    canvas.onPointer = { input in
      inputs.append(input)
    }
    let point = CGPoint(x: 400, y: 300)

    for count in 1 ... 3 {
      try canvas.mouseDown(with: Self.event(
        .leftMouseDown,
        at: point,
        on: canvas,
        clickCount: count,
      ))
      try canvas.mouseUp(with: Self.event(.leftMouseUp, at: point, on: canvas, clickCount: count))
    }

    #expect(Self.kinds(inputs) == [
      "pressed",
      "released",
      "doubleClicked",
      "released",
      "released",
    ])
  }

  @Test(
    arguments: [
      NSEvent.EventType.rightMouseDown,
      .rightMouseDragged,
      .rightMouseUp,
      .otherMouseDown,
      .otherMouseDragged,
      .otherMouseUp,
    ],
  )
  func `a button other than the left one tells nothing`(type: NSEvent.EventType) async throws {
    let canvas = Self.canvas(.centred)
    let event = try Self.event(type, at: CGPoint(x: 400, y: 300), on: canvas)

    await confirmation(expectedCount: 0) { told in
      canvas.onPointer = { _ in
        told()
      }

      switch type {
      case .rightMouseDown: canvas.rightMouseDown(with: event)
      case .rightMouseDragged: canvas.rightMouseDragged(with: event)
      case .rightMouseUp: canvas.rightMouseUp(with: event)
      case .otherMouseDown: canvas.otherMouseDown(with: event)
      case .otherMouseDragged: canvas.otherMouseDragged(with: event)
      default: canvas.otherMouseUp(with: event)
      }
    }
  }
}
