import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
@testable import AppUI

/// The diagram the picture export tests draw: a group holding two boxes, a third box outside
/// it, two arrows with labels and a free note, every item placed by a person.
@MainActor
enum ExportSample {
  /// The grouped boxes of `ArrangeStage.grouped()`, joined by labelled arrows, with a note.
  static func diagram() throws -> Diagram {
    let grouped = try ArrangeStage.grouped()
    let note = try DiagramNote(
      id: DropStage.identifier("note-1"),
      text: "Payments settle overnight",
      pinnedTo: nil,
      position: DiagramPosition(point: Point(x: 500, y: 260), isPlacedByPerson: true),
    )
    return try Diagram(
      title: grouped.title,
      direction: grouped.direction,
      shapes: grouped.shapes,
      connectors: [
        arrow(from: "a", to: "b", label: "Places order"),
        arrow(from: "b", to: "c", label: "Charges card"),
      ],
      notes: [note],
    )
  }

  /// The diagram's scene, laid out as a window lays it out.
  static func scene() throws -> DiagramScene {
    try DiagramScene(diagram: diagram(), measurer: CoreTextMeasurer())
  }

  private static func arrow(
    from: String,
    to: String,
    label: String,
  ) throws -> DiagramConnector {
    try DiagramConnector(
      id: DropStage.identifier("\(from)--\(to)"),
      from: DropStage.identifier(from),
      to: DropStage.identifier(to),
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
}
