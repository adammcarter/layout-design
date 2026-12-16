import AppKit
import CoreGeometry
import Testing
@testable import CanvasView

/// While a drag moves a box, the canvas holds the rest of the drawing still on screen, and
/// the box stays under the pointer.
@MainActor
struct CanvasScrollViewHoldingTests {
  /// How the canvas follows the drawing when the drag begins.
  enum Follow: CaseIterable, CustomTestStringConvertible {
    case opening
    case whole
    case person

    var testDescription: String {
      switch self {
      case .opening: "as it opened"
      case .whole: "whole, after Zoom to Fit"
      case .person: "where the person left it"
      }
    }
  }

  /// How far apart two points are, the wider of across and down.
  private static func distance(
    _ point: CGPoint,
    _ other: CGPoint,
  ) -> CGFloat {
    max(abs(point.x - other.x), abs(point.y - other.y))
  }

  /// Four boxes in a square, `a` at its top-left corner.
  private static func square() throws -> DragStage {
    try DragStage(
      DragStage.boxes([
        "a": Point(x: 0, y: 0),
        "b": Point(x: 300, y: 0),
        "c": Point(x: 0, y: 200),
        "d": Point(x: 300, y: 200),
      ]),
    )
  }

  @Test(arguments: Follow.allCases)
  func `a lone box dragged left moves left on screen`(follow: Follow) throws {
    let stage = try DragStage(DragStage.boxes(["a": Point(x: 0, y: 0)]))
    switch follow {
    case .opening:
      break
    case .whole:
      stage.canvas.showWhole()
    case .person:
      NotificationCenter.default.post(
        name: NSScrollView.willStartLiveScrollNotification,
        object: stage.canvas,
      )
    }
    let before = try stage.shown("a")
    let zoom = stage.canvas.magnification

    _ = try stage.drag("a", by: CGPoint(x: -100, y: 0), steps: 4)

    let after = try stage.shown("a")
    #expect(abs(after.x - (before.x - 100)) < 0.5, "it is at \(after.x), from \(before.x)")
    #expect(abs(after.y - before.y) < 0.5)
    #expect(stage.canvas.magnification == zoom)
  }

  @Test(arguments: [1.0, 1.5, 0.5], [CGPoint(x: -150, y: -120), CGPoint(x: -260, y: 0)])
  func `every other box stays put while one is dragged past the drawing's left or top edge`(
    zoom: CGFloat,
    travel: CGPoint,
  ) throws {
    let stage = try Self.square()
    if zoom != 1 {
      stage.canvas.zoom(to: zoom)
    }
    let before = try stage.shownShapes()
    let start = try stage.middle(of: "a")

    let end = try stage.drag("a", by: travel, steps: 7)

    let after = try stage.shownShapes()
    for name in ["b", "c", "d"] {
      let was = try #require(before[name])
      let now = try #require(after[name])
      #expect(Self.distance(was, now) < 0.5, "\(name) went from \(was) to \(now)")
    }
    let middle = try stage.middle(of: "a")
    #expect(
      Self.distance(middle, end) < 0.5,
      "the box's middle is at \(middle), the pointer at \(end), from \(start)",
    )
  }

  @Test
  func `the same pointer location sent twice moves nothing`() throws {
    let stage = try Self.square()
    let end = try stage.drag("a", by: CGPoint(x: -150, y: -90))
    let scene = stage.canvas.scene
    let shown = try stage.shownShapes()

    try stage.drag(to: end)

    #expect(stage.canvas.scene == scene)
    let again = try stage.shownShapes()
    for (name, point) in shown {
      let now = try #require(again[name])
      #expect(Self.distance(point, now) < 0.01, "\(name) went from \(point) to \(now)")
    }
  }

  @Test(arguments: [1.0, 1.5])
  func `nothing shifts on screen at the drop`(zoom: CGFloat) throws {
    let stage = try Self.square()
    if zoom != 1 {
      stage.canvas.zoom(to: zoom)
    }
    let end = try stage.drag("a", by: CGPoint(x: -150, y: -90), steps: 3)
    let dragged = try stage.shownShapes()

    try stage.release(at: end)
    try stage.answer()

    let dropped = try stage.shownShapes()
    for (name, point) in dragged {
      let now = try #require(dropped[name])
      #expect(Self.distance(point, now) < 0.01, "\(name) went from \(point) to \(now)")
    }
  }

  @Test
  func `a click leaves the canvas showing the drawing as it opened`() throws {
    let stage = try Self.square()
    let middle = try stage.middle(of: "a")

    try stage.press(at: middle)
    try stage.release(at: middle)
    stage.canvas.resize(to: CGSize(width: 1000, height: 900))

    let miss = stage.canvas.miss(across: .middle, down: .middle)
    #expect(abs(miss.x) < 0.5 && abs(miss.y) < 0.5, "it is \(miss) from the middle")
  }
}
