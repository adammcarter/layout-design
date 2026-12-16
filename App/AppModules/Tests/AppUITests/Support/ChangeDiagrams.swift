import CoreDiagram
import CoreGeometry
@testable import AppUI

/// Diagrams of a small shop for the Recent Changes tests: Web Shop (`web`) and Bank (`bank`),
/// placed by a person, joined by an arrow, and what to add, change or take away from them.
enum ChangeDiagrams {
  static func identifier(_ name: String) throws -> ItemIdentifier {
    try ItemIdentifier(validating: name)
  }

  /// A rectangle, 100 by 40, with the title, placed by a person at the point.
  static func box(
    _ name: String,
    title: String,
    at point: Point = Point(x: 0, y: 0),
  ) throws -> DiagramShape {
    try DiagramShape(
      id: identifier(name),
      form: .rectangle,
      title: title,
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

  /// A plain arrow, named for its ends.
  static func arrow(
    _ from: String,
    _ to: String,
  ) throws -> DiagramConnector {
    try DiagramConnector(
      id: identifier("\(from)--\(to)"),
      from: identifier(from),
      to: identifier(to),
      label: "",
      subtitle: "",
      line: DiagramStroke(color: nil, width: 1, pattern: .solid),
      startHead: nil,
      endHead: .filled,
      badge: nil,
      isCrossedOut: false,
      presetName: nil,
    )
  }

  /// A note with the text, pinned to the named item or free.
  static func note(
    _ name: String,
    text: String = "Check this",
    on target: String? = nil,
  ) throws -> DiagramNote {
    try DiagramNote(
      id: identifier(name),
      text: text,
      pinnedTo: target.map(identifier),
      position: DiagramPosition(point: Point(x: 0, y: 300), isPlacedByPerson: true),
    )
  }

  /// A Mermaid card with the title.
  static func card(
    _ name: String,
    title: String,
  ) throws -> DiagramFigure {
    try DiagramFigure(
      id: identifier(name),
      title: title,
      notation: FigureNotation(validating: "mermaid"),
      source: "graph TD; A-->B",
      position: DiagramPosition(point: Point(x: 0, y: 600), isPlacedByPerson: true),
      size: Size(width: 200, height: 100),
    )
  }

  /// The parts of a diagram, to change one at a time before making the diagram.
  struct Parts {
    var title = "Shop"
    var direction = FlowDirection.down
    var shapes: [DiagramShape]
    var connectors: [DiagramConnector]
    var notes: [DiagramNote] = []
    var figures: [DiagramFigure] = []

    func diagram() throws -> Diagram {
      try Diagram(
        title: title,
        direction: direction,
        shapes: shapes,
        connectors: connectors,
        notes: notes,
        figures: figures,
      )
    }
  }

  /// Web Shop and Bank, joined from Web Shop to Bank, with what the edit does.
  static func shop(_ edit: (inout Parts) throws -> Void = { _ in }) throws -> Diagram {
    var parts = try Parts(
      shapes: [
        box("web", title: "Web Shop"),
        box("bank", title: "Bank", at: Point(x: 300, y: 0)),
      ],
      connectors: [arrow("web", "bank")],
    )
    try edit(&parts)
    return try parts.diagram()
  }

  /// The lines the shop gives for a change to the diagram after.
  static func words(
    from before: Diagram,
    to after: Diagram,
  ) -> [String] {
    ChangeWords.lines(of: DiagramDifference(from: before, to: after), from: before, to: after)
      .map(\.words)
  }
}
