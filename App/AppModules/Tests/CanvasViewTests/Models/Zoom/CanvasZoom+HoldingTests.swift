import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// A change to the diagram asked for from outside the canvas, as by a menu of the app's own,
/// holds the canvas where it is through the zoom, as a command of the Edit menu does, and gives
/// the canvas the keyboard focus.
@MainActor
struct CanvasZoomHoldingTests {
  /// A canvas over three boxes, as it opened, in a window that is never shown, with the zoom
  /// that reads it and the keyboard focus with the window itself.
  /// A canvas, the zoom that reads it, and its window.
  private struct Stage {
    let drag: DragStage
    let zoom: CanvasZoom
    let window: NSWindow
  }

  private static func stage() throws -> Stage {
    let size = CGSize(width: 800, height: 600)
    let stage = try DragStage(DragStage.boxes(boxes), in: size)
    stage.canvas.prefersLessMotion = {
      true
    }
    let window = KeyStageWindow(
      contentRect: CGRect(origin: .zero, size: size),
      styleMask: [.titled],
      backing: .buffered,
      defer: true,
    )
    window.isReleasedWhenClosed = false
    window.contentView = stage.canvas
    stage.canvas.layoutSubtreeIfNeeded()
    window.makeFirstResponder(nil)
    let zoom = CanvasZoom()
    zoom.attach(to: stage.canvas)
    return Stage(drag: stage, zoom: zoom, window: window)
  }

  static let boxes: [String: Point] = [
    "a": Point(x: 0, y: 0),
    "b": Point(x: 300, y: 0),
    "c": Point(x: 0, y: 200),
  ]

  @Test(arguments: [Point(x: 900, y: 700), Point(x: -500, y: -400)])
  func `in a window as it opened, an insert growing the drawing moves no box on screen`(
    added: Point,
  ) throws {
    let staged = try Self.stage()
    let (stage, zoom) = (staged.drag, staged.zoom)
    try #require(stage.canvas.following == .opening)
    let before = try stage.shownShapes()

    zoom.holdForChange()
    var places = Self.boxes
    places["new"] = added
    stage.canvas.scene = try DiagramScene(
      diagram: DragStage.boxes(places),
      measurer: CoreTextMeasurer(),
    )

    let after = try stage.shownShapes()
    for (name, point) in before {
      let now = try #require(after[name])
      #expect(
        max(abs(point.x - now.x), abs(point.y - now.y)) < 0.5,
        "\(name) went from \(point) to \(now)",
      )
    }
  }

  @Test
  func `a change from outside the canvas gives the canvas the keyboard focus`() throws {
    let staged = try Self.stage()
    let (stage, zoom, window) = (staged.drag, staged.zoom, staged.window)
    try #require(window.firstResponder !== stage.canvas)

    zoom.holdForChange()

    #expect(window.firstResponder === stage.canvas)
  }
}
