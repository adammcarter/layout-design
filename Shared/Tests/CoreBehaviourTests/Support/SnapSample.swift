import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Diagrams of placed boxes to snap a dragged box against, and the steps of a drag over them.
enum SnapSample {
  /// One of the three lines of a frame along an axis: its start (left or top), its middle,
  /// or its end (right or bottom).
  enum Line: CaseIterable, CustomTestStringConvertible {
    case start
    case middle
    case end

    var testDescription: String {
      switch self {
      case .start: "start"
      case .middle: "middle"
      case .end: "end"
      }
    }

    /// How far the line is from the start of a frame of the length.
    func offset(in length: Double) -> Double {
      switch self {
      case .start: 0
      case .middle: length / 2
      case .end: length
      }
    }
  }

  /// A box a person placed at the point, of the size, in the container if one is given.
  static func box(
    _ id: String,
    x: Double,
    y: Double,
    width: Double = 100,
    height: Double = 40,
    form: ShapeForm = .rectangle,
    in container: String? = nil,
  ) throws -> DiagramShape {
    try Sample.shape(
      id,
      form: form,
      at: Point(x: x, y: y),
      size: Size(width: width, height: height),
      container: container,
    )
  }

  /// A diagram of the shapes and notes, with no connectors.
  static func diagram(
    _ shapes: [DiagramShape],
    notes: [DiagramNote] = [],
  ) throws -> Diagram {
    try Diagram(
      title: "Snapping",
      direction: .down,
      shapes: shapes,
      connectors: [],
      notes: notes,
    )
  }

  /// A box `m`, 100 by 40, at the origin, and a box `t`, 160 by 130, at (400, 300): no
  /// two of the nine gaps between their lines across, nor of the nine down, are within 20
  /// of each other.
  static func pair() throws -> Diagram {
    try diagram([
      box("m", x: 0, y: 0),
      box("t", x: 400, y: 300, width: 160, height: 130),
    ])
  }

  /// A session that selects the named items by clicking their middles (none: only the
  /// pressed one is dragged), presses the middle of the named one, and moves the pointer by
  /// each travel in turn, with the slop.
  static func dragged(
    _ name: String,
    by travels: [Point],
    selecting names: [String] = [],
    slop: Double = CanvasSession.slop,
    of diagram: Diagram,
  ) throws -> CanvasSession {
    let scene = DragSample.scene(of: diagram)
    var session = CanvasSession()
    for (index, selected) in names.enumerated() {
      try session.click(
        at: middle(of: selected, in: scene),
        extending: index > 0,
        on: scene,
        of: diagram,
      )
    }
    let start = try middle(of: name, in: scene)
    session.handle(.pressed(point: start, slop: slop, extending: false), on: scene, of: diagram)
    for travel in travels {
      session.handle(
        .moved(to: DragSample.point(start, movedBy: travel.x, travel.y)),
        on: scene,
        of: diagram,
      )
    }
    return session
  }

  /// The middle of the named shape's frame, or of the named note's card.
  static func middle(
    of name: String,
    in scene: DiagramScene,
  ) throws -> Point {
    if let note = scene.notes.first(where: { $0.id.rawValue == name }) {
      return note.frame.center
    }
    return try DragSample.middle(of: name, in: scene)
  }

  /// The named shape's frame where the session shows it.
  static func shownFrame(
    of name: String,
    in session: CanvasSession,
    of diagram: Diagram,
  ) throws -> Rect {
    try DragSample.frame(of: name, in: DragSample.scene(of: session.shown(diagram)))
  }
}
