import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Diagrams to drag shapes about in, each with the scene the window would draw for it.
enum DragSample {
  /// Three boxes a person placed, 100 by 40: `a` at the origin, `b` 200 to its right and
  /// `c` 100 below it.
  static func placed() throws -> Diagram {
    try Diagram(
      title: "Placed",
      direction: .down,
      shapes: [
        Sample.box("a", x: 0),
        Sample.box("b", x: 200),
        Sample.box("c", x: 0, y: 100),
      ],
      connectors: [],
      notes: [],
    )
  }

  /// A diagram with nothing placed, so the scene arranges it: a frame `inner` holding `a` and
  /// `b` inside a frame `outer` that also holds `d`; `c`, an ellipse, `e`, a diamond, and an
  /// empty sized frame outside them; connectors between them, and notes on a shape, on a
  /// connector and on nothing.
  static func arranged(_ direction: FlowDirection = .down) throws -> Diagram {
    try Diagram(
      title: "Arranged",
      direction: direction,
      shapes: [
        Sample.shape("outer", form: .frame),
        Sample.shape("inner", form: .frame, container: "outer"),
        Sample.shape("a", container: "inner"),
        Sample.shape("b", title: Sample.text(count: 16), container: "inner"),
        Sample.shape("c", form: .ellipse),
        Sample.shape("d", container: "outer"),
        Sample.shape("e", form: .diamond),
        Sample.shape("sized", form: .frame, size: Size(width: 300, height: 200)),
      ],
      connectors: [
        Sample.connector("a--b", from: "a", to: "b", label: "calls"),
        Sample.connector("b--c", from: "b", to: "c"),
        Sample.connector("c--d", from: "c", to: "d", label: "sends"),
        Sample.connector("d--e", from: "d", to: "e"),
        Sample.connector("e--a", from: "e", to: "a"),
      ],
      notes: [
        Sample.note("note-1", pinnedTo: "b"),
        Sample.note("note-2", pinnedTo: "c--d"),
        Sample.note("note-3"),
      ],
    )
  }

  /// Frames holding placed boxes: `x` in a wrapping frame `inner`, in a wrapping frame
  /// `outer` that also holds `y`; `z` in a frame `holder` with a size and a place of its own;
  /// and `w` alone.
  static func nested() throws -> Diagram {
    try Diagram(
      title: "Nested",
      direction: .down,
      shapes: [
        Sample.shape("outer", form: .frame),
        Sample.shape("inner", form: .frame, container: "outer"),
        Sample.shape(
          "x",
          at: Point(x: 100, y: 100),
          size: Size(width: 100, height: 40),
          container: "inner",
        ),
        Sample.shape(
          "y",
          at: Point(x: 100, y: 300),
          size: Size(width: 100, height: 40),
          container: "outer",
        ),
        Sample.shape(
          "holder",
          form: .frame,
          at: Point(x: 600, y: 0),
          size: Size(width: 300, height: 200),
        ),
        Sample.shape(
          "z",
          at: Point(x: 650, y: 80),
          size: Size(width: 100, height: 40),
          container: "holder",
        ),
        Sample.box("w", x: 600, y: 400),
      ],
      connectors: [Sample.connector("x--w", from: "x", to: "w")],
      notes: [],
    )
  }

  /// The scene the window draws for the diagram.
  static func scene(of diagram: Diagram) -> DiagramScene {
    DiagramScene(diagram: diagram, measurer: FixedWidthMeasurer())
  }

  /// The named shape's frame in the scene.
  static func frame(
    of name: String,
    in scene: DiagramScene,
  ) throws -> Rect {
    try #require(Sample.frames(in: scene)[name])
  }

  /// The middle of the named shape's frame in the scene, which a press there lands on.
  static func middle(
    of name: String,
    in scene: DiagramScene,
  ) throws -> Point {
    try frame(of: name, in: scene).center
  }

  /// The point moved across and down by the given amounts.
  static func point(
    _ point: Point,
    movedBy across: Double,
    _ down: Double,
  ) -> Point {
    Point(x: point.x + across, y: point.y + down)
  }

  /// A move of the named shape to the point.
  static func move(
    _ name: String,
    to point: Point,
    byPerson: Bool = true,
  ) throws -> DiagramEdit {
    try .move(
      Sample.identifier(name),
      to: DiagramPosition(point: point, isPlacedByPerson: byPerson),
    )
  }
}
