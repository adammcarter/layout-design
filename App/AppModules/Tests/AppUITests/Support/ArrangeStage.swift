import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import AppUI
@testable import CanvasView

/// The diagram the Arrange menu's window tests work on, and where a canvas shows its boxes.
@MainActor
enum ArrangeStage {
  /// A wrapping group `g` holding `a` at the origin and `b` 200 to its right, then `c` at
  /// (500, 100); every box 100 by 40, placed by a person; `a` joined to `b`.
  static func grouped() throws -> Diagram {
    let plain = try DropStage.diagram(placed: true)
    var shapes = plain.shapes
    shapes[0].container = try DropStage.identifier("g")
    shapes[1].container = try DropStage.identifier("g")
    shapes[2].position = DiagramPosition(point: Point(x: 500, y: 100), isPlacedByPerson: true)
    let group = try DiagramShape(
      id: DropStage.identifier("g"),
      form: .frame,
      title: "Group",
      subtitle: "",
      detail: "",
      icon: nil,
      fill: nil,
      outline: DiagramStroke(color: nil, width: 1, pattern: .dashed),
      cornerRadius: 12,
      badge: nil,
      isCrossedOut: false,
      container: nil,
      position: nil,
      size: nil,
      presetName: nil,
    )
    return try Diagram(
      title: plain.title,
      direction: plain.direction,
      shapes: [group] + shapes,
      connectors: plain.connectors,
      notes: [],
    )
  }

  /// The items each item is chosen on in `grouped()`.
  static func selection(for item: ArrangeItem) -> [String] {
    switch item {
    case .bringToFront: ["a"]
    case .sendToBack: ["c"]
    case .align: ["b", "c"]
    case .distribute: ["a", "b", "c"]
    case .tidyUp: ["a", "b"]
    case .group: ["c"]
    case .ungroup: ["g"]
    }
  }

  /// Takes a step of the Arrange menu on boxes `a`, `b` and `c` with `a` joined to `b`:
  /// `a` to the front, `c` to the back, `a` and `b` aligned by their tops, all three
  /// spaced out down, the whole diagram tidied up with nothing selected, or `a` and `b`
  /// grouped; for an ungroup, grouped and then ungrouped.
  static func take(
    _ name: CanvasHistory.StepName,
    in live: LiveDiagram,
  ) async throws {
    switch name {
    case .bringToFront, .sendToBack:
      try select([name == .bringToFront ? "a" : "c"], in: live)
      live.reorder(name == .bringToFront ? .front : .back)
    case .align:
      try select(["a", "b"], in: live)
      live.align(.top)
    case .distribute:
      try select(["a", "b", "c"], in: live)
      live.distribute(.vertical)
    case .tidyUp:
      try select([], in: live)
      live.tidyUp()
    default:
      try select(["a", "b"], in: live)
      live.groupSelection()
      live.textEdit(.cancelled)
      if name == .ungroup {
        try select(["group"], in: live)
        live.ungroupSelection()
      }
    }
  }

  /// Selects exactly the named items.
  static func select(
    _ names: [String],
    in live: LiveDiagram,
  ) throws {
    let expected = try Set(names.map(DropStage.identifier))
    live.select(expected)
    try #require(live.session.selection == expected)
  }

  /// The named shape's top-left corner where the canvas shows it, in points from the canvas's
  /// own top-left corner, through AppKit's own conversion.
  static func shown(
    _ name: String,
    on canvas: CanvasScrollView,
  ) throws -> CGPoint {
    let shape = try #require(canvas.scene.shapes.first { $0.id.rawValue == name })
    let area = CanvasArea.rect(around: canvas.scene)
    let inDrawing = CGPoint(x: shape.frame.minX - area.minX, y: shape.frame.minY - area.minY)
    let point = canvas.drawing.convert(inDrawing, to: canvas)
    return CGPoint(x: point.x, y: canvas.isFlipped ? point.y : canvas.bounds.height - point.y)
  }
}
