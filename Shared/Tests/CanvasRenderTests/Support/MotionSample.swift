import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry

/// Diagrams for the motion of a change, and the motion between two of them: boxes `a`, `b` and
/// `c`, a box `lone` with no arrows, arrows `a--b` (labelled) and `b--c`, a note `note-a`
/// pinned to `a`, a note `note-ab` pinned to `a--b`, a free note `note-free` and a figure `fig`.
enum MotionSample {
  static func identifier(_ name: String) throws -> ItemIdentifier {
    try ItemIdentifier(validating: name)
  }

  static func box(
    _ name: String,
    at point: Point,
    title: String? = nil,
  ) throws -> DiagramShape {
    try DiagramShape(
      id: identifier(name),
      form: .rectangle,
      title: title ?? name,
      subtitle: "",
      detail: "",
      icon: nil,
      fill: nil,
      outline: DiagramStroke(color: nil, width: 1, pattern: .solid),
      cornerRadius: 12,
      badge: nil,
      isCrossedOut: false,
      container: nil,
      position: DiagramPosition(point: point, isPlacedByPerson: true),
      size: Size(width: 100, height: 40),
      presetName: nil,
    )
  }

  static func arrow(
    from start: String,
    to end: String,
    label: String = "",
  ) throws -> DiagramConnector {
    try DiagramConnector(
      id: identifier("\(start)--\(end)"),
      from: identifier(start),
      to: identifier(end),
      label: label,
      subtitle: "",
      line: DiagramStroke(color: nil, width: 1, pattern: .solid),
      startHead: nil,
      endHead: .filled,
      badge: nil,
      isCrossedOut: false,
      presetName: nil,
    )
  }

  static func note(
    _ name: String,
    pinnedTo target: String?,
    at point: Point,
  ) throws -> DiagramNote {
    try DiagramNote(
      id: identifier(name),
      text: name,
      pinnedTo: target.map(identifier),
      position: DiagramPosition(point: point, isPlacedByPerson: true),
    )
  }

  /// The sample diagram.
  static func diagram() throws -> Diagram {
    let figure = try DiagramFigure(
      id: identifier("fig"),
      title: "",
      notation: FigureNotation(validating: "mermaid"),
      source: "graph TD; a --> b",
      position: DiagramPosition(point: Point(x: 600, y: 0), isPlacedByPerson: true),
      size: Size(width: 200, height: 120),
    )
    return try Diagram(
      title: "Sample",
      direction: .down,
      shapes: [
        box("a", at: Point(x: 0, y: 0)),
        box("b", at: Point(x: 300, y: 0)),
        box("c", at: Point(x: 0, y: 200)),
        box("lone", at: Point(x: 300, y: 200)),
      ],
      connectors: [
        arrow(from: "a", to: "b", label: "calls"),
        arrow(from: "b", to: "c"),
      ],
      notes: [
        note("note-a", pinnedTo: "a", at: Point(x: 0, y: 100)),
        note("note-ab", pinnedTo: "a--b", at: Point(x: 150, y: 100)),
        note("note-free", pinnedTo: nil, at: Point(x: 300, y: 320)),
      ],
    ).applying([.addFigure(figure)])
  }

  /// The sample diagram with the named items removed, each with what cannot stand without it,
  /// and the boxes given added.
  static func diagram(
    removing names: [String],
    adding boxes: [String: Point] = [:],
  ) throws -> Diagram {
    let removals = try names.map { name in
      try DiagramEdit.remove(identifier(name))
    }
    let additions = try boxes.keys.sorted().map { name in
      try DiagramEdit.addShape(box(name, at: boxes[name] ?? .zero))
    }
    return try diagram().applying(removals + additions)
  }

  /// Boxes `box0`, `box1`, … in rows of ten, each titled its name and the suffix, then the
  /// extra shapes, with as many arrows as asked: each box to the next in its row, then each box to
  /// the one below it.
  static func grid(
    _ count: Int,
    titled suffix: String = "",
    arrows: Int = 0,
    plus extra: [DiagramShape] = [],
  ) throws -> Diagram {
    let boxes = try (0 ..< count).map { index in
      try box(
        "box\(index)",
        at: Point(x: Double(index % 10) * 150, y: Double(index / 10) * 100),
        title: "box\(index)\(suffix)",
      )
    }
    let across = (0 ..< count).filter { index in
      index % 10 < 9 && index + 1 < count
    }
    .map { index in
      (index, index + 1)
    }
    let down = (0 ..< count).filter { index in
      index + 10 < count
    }
    .map { index in
      (index, index + 10)
    }
    let connectors = try (across + down).prefix(arrows).map { start, end in
      try arrow(from: "box\(start)", to: "box\(end)")
    }
    return try Diagram(
      title: "Grid",
      direction: .down,
      shapes: boxes + extra,
      connectors: connectors,
      notes: [],
    )
  }

  static func scene(_ diagram: Diagram) -> DiagramScene {
    DiagramScene(diagram: diagram, measurer: CoreTextMeasurer())
  }

  /// The motion of the change from one diagram to the other, drawn from the scene before unless
  /// told there is none; the items it added and the arrows ending on them arrive. Reduced when
  /// asked, as for Reduce Motion.
  static func motion(
    from before: Diagram,
    to after: Diagram,
    hasSceneBefore: Bool = true,
    isReduced: Bool = false,
  ) -> CanvasMotion {
    let difference = DiagramDifference(from: before, to: after)
    let shapes = Set(difference.shapes.added.map(\.id))
    let arrows = after.connectors.filter { connector in
      shapes.contains(connector.from) || shapes.contains(connector.to)
    }
    let arriving = shapes.union(difference.notes.added.map(\.id))
      .union(difference.figures.added.map(\.id))
      .union(arrows.map(\.id))
    return CanvasMotion(
      from: hasSceneBefore ? scene(before) : nil,
      to: scene(after),
      difference: difference,
      arriving: arriving,
      isReduced: isReduced,
    )
  }
}
