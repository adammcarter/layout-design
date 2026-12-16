import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Diagrams for the Arrange menu: what a selection becomes once its batch is saved.
enum ArrangeSample {
  /// A shape of the size, placed by a person at the point, in the container if any.
  static func box(
    _ id: String,
    x: Double,
    y: Double,
    width: Double = 100,
    height: Double = 40,
    container: String? = nil,
  ) throws -> DiagramShape {
    try Sample.shape(
      id,
      at: Point(x: x, y: y),
      size: Size(width: width, height: height),
      container: container,
    )
  }

  /// Boxes `p` (100 by 40 at the origin), `q` (60 by 80 at 200, 100) and `r` (120 by 40 at
  /// 50, 300), a person's places all; `p--q` with `note-1` on it, `note-2` on `q` and a
  /// free `note-3` at (400, 400), placed by a person.
  static func boxes() throws -> Diagram {
    try Diagram(
      title: "Boxes",
      direction: .down,
      shapes: [
        box("p", x: 0, y: 0),
        box("q", x: 200, y: 100, width: 60, height: 80),
        box("r", x: 50, y: 300, width: 120, height: 40),
      ],
      connectors: [Sample.connector("p--q", from: "p", to: "q")],
      notes: [
        Sample.note("note-1", pinnedTo: "p--q"),
        Sample.note("note-2", pinnedTo: "q"),
        Sample.note("note-3", at: Point(x: 400, y: 400)),
      ],
    )
  }

  /// Four boxes 100 by 40 in a row at the given left edges, `a` to `d`, all at the top.
  static func row(_ lefts: [Double]) throws -> Diagram {
    try Diagram(
      title: "Row",
      direction: .down,
      shapes: zip(["a", "b", "c", "d"], lefts).map { name, left in
        try box(name, x: left, y: 0)
      },
      connectors: [],
      notes: [],
    )
  }

  /// Four boxes 100 by 40 in a column at the given top edges, `a` to `d`, all at the left.
  static func column(_ tops: [Double]) throws -> Diagram {
    try Diagram(
      title: "Column",
      direction: .down,
      shapes: zip(["a", "b", "c", "d"], tops).map { name, top in
        try box(name, x: 0, y: top)
      },
      connectors: [],
      notes: [],
    )
  }

  /// A session with exactly the named items selected.
  static func session(selecting names: [String]) throws -> CanvasSession {
    var session = CanvasSession()
    try session.select(Set(names.map(Sample.identifier)))
    return session
  }

  /// Every shape's frame and every note's card in the diagram's scene, by name.
  static func places(in diagram: Diagram) -> [String: Rect] {
    let scene = DragSample.scene(of: diagram)
    var places = Sample.frames(in: scene)
    for note in scene.notes {
      places[note.id.rawValue] = note.frame
    }
    return places
  }

  /// The ids of the scene's shapes in drawing order.
  static func drawingOrder(of diagram: Diagram) -> [String] {
    DragSample.scene(of: diagram).shapes.map(\.id.rawValue)
  }
}
