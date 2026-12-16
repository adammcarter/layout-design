import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// A canvas in no window that hands the left button to a real session over a stored diagram,
/// and shows what the session shows after every step, as a window does.
@MainActor
final class DragStage {
  let canvas: CanvasScrollView
  private(set) var stored: Diagram
  private(set) var session = CanvasSession()
  private let measurer = CoreTextMeasurer()

  init(
    _ diagram: Diagram,
    in size: CGSize = CGSize(width: 800, height: 600),
  ) {
    stored = diagram
    canvas = CanvasScrollView.laidOut(
      scene: DiagramScene(diagram: diagram, measurer: measurer),
      in: size,
    )
    canvas.onPointer = { [unowned self] input in
      take(input)
    }
  }

  /// Boxes 100 by 40 a person placed at the given points, named in order.
  static func boxes(_ places: [String: Point]) throws -> Diagram {
    try Diagram(
      title: "Boxes",
      direction: .down,
      shapes: places.keys.sorted().map { name in
        try DiagramShape(
          id: ItemIdentifier(validating: name),
          form: .rectangle,
          title: name,
          subtitle: "",
          detail: "",
          icon: nil,
          fill: nil,
          outline: DiagramStroke(color: nil, width: 1, pattern: .solid),
          cornerRadius: 12,
          badge: nil,
          isCrossedOut: false,
          container: nil,
          position: places[name].map { point in
            DiagramPosition(point: point, isPlacedByPerson: true)
          },
          size: Size(width: 100, height: 40),
          presetName: nil,
        )
      },
      connectors: [],
      notes: [],
    )
  }

  /// One step of the pointer: the session takes it and the canvas shows the result.
  private func take(_ input: PointerInput) {
    session.handle(input, on: canvas.scene, of: stored)
    show()
  }

  private func show() {
    canvas.scene = DiagramScene(diagram: session.shown(stored), measurer: measurer)
      .selecting(session.selection)
      .showing(selectionBox: session.selectionBox)
  }

  /// The store saves the drop and answers with the saved diagram.
  func answer() throws {
    stored = try stored.applying(session.edits(on: stored))
    session.follow(stored)
    session.settle()
    show()
  }

  /// The named shape's top-left corner where the canvas shows it, in points from the canvas's
  /// own top-left corner, through AppKit's own conversion.
  func shown(_ name: String) throws -> CGPoint {
    let shape = try #require(canvas.scene.shapes.first { $0.id.rawValue == name })
    let area = CanvasArea.rect(around: canvas.scene)
    let inDrawing = CGPoint(x: shape.frame.minX - area.minX, y: shape.frame.minY - area.minY)
    return fromTop(canvas.drawing.convert(inDrawing, to: canvas))
  }

  /// Where every shape is shown.
  func shownShapes() throws -> [String: CGPoint] {
    var shown: [String: CGPoint] = [:]
    for shape in canvas.scene.shapes {
      shown[shape.id.rawValue] = try self.shown(shape.id.rawValue)
    }
    return shown
  }

  /// The middle of the named shape, in points from the canvas's top-left corner.
  func middle(of name: String) throws -> CGPoint {
    let shape = try #require(canvas.scene.shapes.first { $0.id.rawValue == name })
    let corner = try shown(name)
    let zoom = canvas.magnification
    return CGPoint(
      x: corner.x + shape.frame.size.width / 2 * zoom,
      y: corner.y + shape.frame.size.height / 2 * zoom,
    )
  }

  func press(at point: CGPoint) throws {
    try canvas.mouseDown(with: event(.leftMouseDown, at: point))
  }

  func drag(to point: CGPoint) throws {
    try canvas.mouseDragged(with: event(.leftMouseDragged, at: point))
  }

  func release(at point: CGPoint) throws {
    try canvas.mouseUp(with: event(.leftMouseUp, at: point))
  }

  /// A press on the named shape's middle and a drag by the travel in points on screen, in
  /// the given number of even steps.
  func drag(
    _ name: String,
    by travel: CGPoint,
    steps: Int = 1,
  ) throws -> CGPoint {
    let start = try middle(of: name)
    try press(at: start)
    var end = start
    for step in 1 ... steps {
      let part = CGFloat(step) / CGFloat(steps)
      end = CGPoint(x: start.x + travel.x * part, y: start.y + travel.y * part)
      try drag(to: end)
    }
    return end
  }

  /// A point of the canvas measured from its top-left corner, whichever way up it is.
  private func fromTop(_ point: CGPoint) -> CGPoint {
    CGPoint(x: point.x, y: canvas.isFlipped ? point.y : canvas.bounds.height - point.y)
  }

  private func event(
    _ type: NSEvent.EventType,
    at point: CGPoint,
  ) throws -> NSEvent {
    try #require(
      NSEvent.mouseEvent(
        with: type,
        location: canvas.convert(fromTop(point), to: nil),
        modifierFlags: [],
        timestamp: 0,
        windowNumber: 0,
        context: nil,
        eventNumber: 0,
        clickCount: 1,
        pressure: 1,
      ),
    )
  }
}
