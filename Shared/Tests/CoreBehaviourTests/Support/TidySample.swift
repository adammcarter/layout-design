import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Diagrams for Tidy Up, and the layouts a tidied diagram or selection is held against.
enum TidySample {
  /// `DragSample.arranged` flowing the given way, with `a` given a size of 160 by 90 by a
  /// person, then every shape and every note placed by a person where its scene drew it, each
  /// moved on by a step of its own, so that nothing sits where the layout would put it.
  static func scattered(_ direction: FlowDirection = .down) throws -> Diagram {
    let sized = try DragSample.arranged(direction).applying([
      .resize(Sample.identifier("a"), to: Size(width: 160, height: 90)),
    ])
    let scene = DragSample.scene(of: sized)
    let shapeMoves = scene.shapes.enumerated().map { index, shape in
      DiagramEdit.move(
        shape.id,
        to: DiagramPosition(
          point: Point(
            x: shape.frame.minX + Double(index) * 37,
            y: shape.frame.minY - Double(index) * 23,
          ),
          isPlacedByPerson: true,
        ),
      )
    }
    let noteMoves = scene.notes.enumerated().map { index, note in
      DiagramEdit.move(
        note.id,
        to: DiagramPosition(
          point: Point(x: note.frame.minX - Double(index) * 29, y: note.frame.minY + 41),
          isPlacedByPerson: true,
        ),
      )
    }
    return try sized.applying(shapeMoves + noteMoves)
  }

  /// The diagram with no place for any shape or note, and nothing else changed.
  static func unplaced(_ diagram: Diagram) throws -> Diagram {
    try unplacing(
      diagram.shapes.map(\.id.rawValue) + diagram.notes.map(\.id.rawValue),
      in: diagram,
    )
  }

  /// The diagram with the named shapes and notes given no place, and nothing else changed.
  static func unplacing(
    _ names: [String],
    in diagram: Diagram,
  ) throws -> Diagram {
    try diagram.applying(names.map { name in
      try DiagramEdit.move(Sample.identifier(name), to: nil)
    })
  }

  /// A diagram of only the named shapes, with no places, each in its container when that is
  /// named too and at the top otherwise, the connectors whose two ends are named, no notes,
  /// and the same title and flow: what the layout of only them is worked out from.
  static func only(
    _ names: [String],
    of diagram: Diagram,
  ) throws -> Diagram {
    let kept = Set(names)
    let shapes = diagram.shapes.filter { shape in
      kept.contains(shape.id.rawValue)
    }.map { shape in
      var alone = shape
      alone.position = nil
      if let container = shape.container, !kept.contains(container.rawValue) {
        alone.container = nil
      }
      return alone
    }
    return try Diagram(
      title: diagram.title,
      direction: diagram.direction,
      shapes: shapes,
      connectors: diagram.connectors.filter { connector in
        kept.contains(connector.from.rawValue) && kept.contains(connector.to.rawValue)
      },
      notes: [],
    )
  }

  /// The batch Tidy Up saves with the named items selected, and the diagram once it is saved.
  static func tidy(
    selecting names: [String],
    in diagram: Diagram,
  ) throws -> (edits: [DiagramEdit], after: Diagram) {
    let edits = try ArrangeSample.session(selecting: names).tidying(
      on: DragSample.scene(of: diagram),
      of: diagram,
      measurer: FixedWidthMeasurer(),
    )
    return try (edits, diagram.applying(edits))
  }

  /// The named frames moved so that the top-left of their bounds is the origin.
  static func fromCorner(
    of names: [String],
    in frames: [String: Rect],
  ) throws -> [String: Rect] {
    let corner = try #require(corner(of: names, in: frames))
    var moved: [String: Rect] = [:]
    for name in names {
      let frame = try #require(frames[name], "\(name)")
      moved[name] = Rect(
        origin: Point(x: frame.minX - corner.x, y: frame.minY - corner.y),
        size: frame.size,
      )
    }
    return moved
  }

  /// The top-left corner of the bounds of the named frames; none when none is there.
  static func corner(
    of names: [String],
    in frames: [String: Rect],
  ) -> Point? {
    let bounds = names.compactMap { frames[$0] }.reduce(nil as Rect?) { bounds, frame in
      bounds?.union(frame) ?? frame
    }
    return bounds?.origin
  }

  /// Whether the two rectangles are the same, give or take a millionth of a point.
  static func isClose(
    _ one: Rect?,
    _ other: Rect?,
  ) -> Bool {
    guard let one, let other else {
      return one == nil && other == nil
    }

    let give = 0.000_001
    return abs(one.minX - other.minX) < give && abs(one.minY - other.minY) < give
      && abs(one.size.width - other.size.width) < give
      && abs(one.size.height - other.size.height) < give
  }

  /// Whether the edit is a move.
  static func isMove(_ edit: DiagramEdit) -> Bool {
    if case .move = edit {
      return true
    }
    return false
  }
}
