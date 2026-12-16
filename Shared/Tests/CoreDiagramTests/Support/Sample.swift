import CoreDiagram
import CoreGeometry

/// Small builders for sample items, made only through the public initialisers.
enum Sample {
  static let color = DiagramColor(
    red: 0.2,
    green: 0.4,
    blue: 0.6,
    opacity: 1,
  )

  static let stroke = DiagramStroke(
    color: color,
    width: 1,
    pattern: .solid,
  )

  static func identifier(_ text: String) throws(DiagramError) -> ItemIdentifier {
    try ItemIdentifier(validating: text)
  }

  static func shape(
    _ id: String,
    form: ShapeForm = .rectangle,
    title: String = "Title",
    container: String? = nil,
  ) throws(DiagramError) -> DiagramShape {
    try DiagramShape(
      id: identifier(id),
      form: form,
      title: title,
      subtitle: "",
      detail: "",
      icon: nil,
      fill: color,
      outline: stroke,
      cornerRadius: 4,
      badge: nil,
      isCrossedOut: false,
      container: container.map(identifier),
      position: nil,
      size: nil,
      presetName: nil,
    )
  }

  static func connector(
    _ id: String,
    from: String,
    to: String,
  ) throws(DiagramError) -> DiagramConnector {
    try DiagramConnector(
      id: identifier(id),
      from: identifier(from),
      to: identifier(to),
      label: "",
      subtitle: "",
      line: stroke,
      startHead: nil,
      endHead: .filled,
      badge: nil,
      isCrossedOut: false,
      presetName: nil,
    )
  }

  static func note(
    _ id: String,
    pinnedTo: String? = nil,
  ) throws(DiagramError) -> DiagramNote {
    try DiagramNote(
      id: identifier(id),
      text: "A note",
      pinnedTo: pinnedTo.map(identifier),
      position: nil,
    )
  }

  static func diagram(
    shapes: [DiagramShape] = [],
    connectors: [DiagramConnector] = [],
    notes: [DiagramNote] = [],
  ) throws(DiagramError) -> Diagram {
    try Diagram(
      title: "Sample",
      direction: .down,
      shapes: shapes,
      connectors: connectors,
      notes: notes,
    )
  }
}
