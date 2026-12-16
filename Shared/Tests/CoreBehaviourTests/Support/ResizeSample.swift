import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Diagrams to resize boxes in, and where a box's handles sit, worked out by hand.
enum ResizeSample {
  /// Where box `a` of `boxed()` sits, placed and sized by a person.
  static let frame = Rect(x: 100, y: 100, width: 200, height: 100)

  /// Box `a` over `frame`, and box `b`, 100 by 40, at (500, 130), its middle level with
  /// `a`'s, joined by `a--b`; both placed by a person.
  static func boxed(notes: [DiagramNote] = []) throws -> Diagram {
    try Diagram(
      title: "Boxed",
      direction: .down,
      shapes: [
        Sample.shape("a", at: frame.origin, size: frame.size),
        Sample.box("b", x: 500, y: 130),
      ],
      connectors: [Sample.connector("a--b", from: "a", to: "b")],
      notes: notes,
    )
  }

  /// A box `a` 600 by 400 at (100, 100), roomy enough for handles at 10% zoom, and `b`
  /// to its right, joined by `a--b`.
  static func roomy() throws -> Diagram {
    try Diagram(
      title: "Roomy",
      direction: .down,
      shapes: [
        Sample.shape("a", at: Point(x: 100, y: 100), size: Size(width: 600, height: 400)),
        Sample.box("b", x: 1000, y: 280),
      ],
      connectors: [Sample.connector("a--b", from: "a", to: "b")],
      notes: [],
    )
  }

  /// Where the handle at the edge sits on the frame.
  static func point(
    of edge: HandleEdge,
    on frame: Rect,
  ) -> Point {
    switch edge {
    case .topLeft:
      Point(x: frame.minX, y: frame.minY)
    case .top:
      Point(x: frame.center.x, y: frame.minY)
    case .topRight:
      Point(x: frame.maxX, y: frame.minY)
    case .right:
      Point(x: frame.maxX, y: frame.center.y)
    case .bottomRight:
      Point(x: frame.maxX, y: frame.maxY)
    case .bottom:
      Point(x: frame.center.x, y: frame.maxY)
    case .bottomLeft:
      Point(x: frame.minX, y: frame.maxY)
    case .left:
      Point(x: frame.minX, y: frame.center.y)
    }
  }

  /// The named shape's frame in the scene of the diagram as the session shows it.
  static func shownFrame(
    of name: String,
    in session: CanvasSession,
    of diagram: Diagram,
  ) throws -> Rect {
    try DragSample.frame(of: name, in: DragSample.scene(of: session.shown(diagram)))
  }

  /// A resize of the named shape to the size.
  static func resize(
    _ name: String,
    to size: Size,
  ) throws -> DiagramEdit {
    try .resize(Sample.identifier(name), to: size)
  }
}
