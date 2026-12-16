import AppKit
import CoreGeometry
import Testing
@testable import CanvasView

/// While a selection box is drawn, the canvas never moves: the drawing stays where it was on
/// screen, wherever the pointer goes.
@MainActor
struct CanvasSelectionBoxTests {
  /// How far apart two points are, the wider of across and down.
  private static func distance(
    _ point: CGPoint,
    _ other: CGPoint,
  ) -> CGFloat {
    max(abs(point.x - other.x), abs(point.y - other.y))
  }

  @Test(arguments: [1.0, 1.5, 0.5], [CGPoint(x: -400, y: -300), CGPoint(x: -900, y: 0)])
  func `nothing moves on screen while a box is drawn past the drawing's left or top edge`(
    zoom: CGFloat,
    travel: CGPoint,
  ) throws {
    let stage = try DragStage(
      DragStage.boxes([
        "a": Point(x: 0, y: 0),
        "b": Point(x: 300, y: 0),
        "c": Point(x: 0, y: 200),
        "d": Point(x: 300, y: 200),
      ]),
    )
    if zoom != 1 {
      stage.canvas.zoom(to: zoom)
    }
    let before = try stage.shownShapes()
    let shown = stage.canvas.contentView.bounds
    let bounds = stage.canvas.scene.bounds
    // Between `a` and `b`, on empty canvas.
    let middleOfA = try stage.middle(of: "a")
    let start = CGPoint(x: middleOfA.x + 150 * zoom, y: middleOfA.y)

    try stage.press(at: start)
    for step in 1 ... 5 {
      let part = CGFloat(step) / 5
      try stage.drag(to: CGPoint(x: start.x + travel.x * part, y: start.y + travel.y * part))
    }

    #expect(stage.canvas.scene.selectionBox != nil)
    #expect(stage.canvas.scene.bounds == bounds)
    #expect(stage.canvas.contentView.bounds == shown)
    let after = try stage.shownShapes()
    for (name, was) in before {
      let now = try #require(after[name])
      #expect(Self.distance(was, now) < 0.5, "\(name) went from \(was) to \(now)")
    }
  }
}
