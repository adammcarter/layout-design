import CoreDiagram
import CorePresets
import Foundation
import MCP

/// A diagram in the agent's words, read back through the presets, never with a position or a
/// size. A shape or connector no preset made reads back as its plain form. Mermaid blocks are
/// listed under mermaid only when there are any.
enum DiagramReadout {
  /// The diagram as compact JSON text on one line, with sorted keys.
  static func json(of diagram: Diagram) -> String {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    guard let data = try? encoder.encode(value(of: diagram)),
          let json = String(bytes: data, encoding: .utf8)
    else {
      return "{}"
    }

    return json
  }

  static func value(of diagram: Diagram) -> Value {
    var fields: [String: Value] = [
      "title": .string(diagram.title),
      "direction": .string(diagram.direction == .down ? "down" : "right"),
      "nodes": .array(diagram.shapes.map(node)),
      "edges": .array(diagram.connectors.map(edge)),
      "notes": .array(diagram.notes.map(note)),
    ]
    if !diagram.figures.isEmpty {
      fields["mermaid"] = .array(diagram.figures.map(block))
    }
    return .object(fields)
  }

  /// How many boxes, groups, arrows and notes the diagram holds, and Mermaid blocks when it
  /// has any, in words.
  static func summary(of diagram: Diagram) -> String {
    let groups = diagram.shapes.count(where: { $0.form == .frame })
    let boxes = diagram.shapes.count - groups
    var counts = [
      count(boxes, "box", "boxes"),
      count(groups, "group", "groups"),
      count(diagram.connectors.count, "arrow", "arrows"),
      count(diagram.notes.count, "note", "notes"),
    ]
    if !diagram.figures.isEmpty {
      counts.append(count(diagram.figures.count, "Mermaid block", "Mermaid blocks"))
    }
    let last = counts.removeLast()
    return counts.joined(separator: ", ") + " and " + last
  }

  static func kind(of shape: DiagramShape) -> String {
    preset(of: shape).word
  }

  /// The preset the shape remembers, or the plain preset of its form when it remembers none.
  static func preset(of shape: DiagramShape) -> ShapePreset {
    if let preset = ShapePreset(describing: shape) {
      return preset
    }

    return switch shape.form {
    case .rectangle:
      .rectangle
    case .ellipse:
      .ellipse
    case .diamond:
      .diamond
    case .frame:
      .group
    case .textOnly:
      .text
    }
  }

  private static func node(_ shape: DiagramShape) -> Value {
    var fields: [String: Value] = [
      "id": .string(shape.id.rawValue),
      "kind": .string(kind(of: shape)),
      "name": .string(shape.title),
    ]
    fields["tech"] = text(shape.subtitle)
    fields["description"] = text(shape.detail)
    fields["parent"] = shape.container.map { container in .string(container.rawValue) }
    fields["status"] = BadgePreset(describing: shape).map { status in .string(status.word) }
    fields["color"] = ColorName(describing: shape).map { color in .string(color.word) }
    return .object(fields)
  }

  private static func edge(_ connector: DiagramConnector) -> Value {
    var fields: [String: Value] = [
      "id": .string(connector.id.rawValue),
      "from": .string(connector.from.rawValue),
      "to": .string(connector.to.rawValue),
      "kind": .string(ConnectorPreset(describing: connector)?.word ?? ConnectorPreset.plain.word),
    ]
    fields["label"] = text(connector.label)
    fields["tech"] = text(connector.subtitle)
    fields["arrows"] = ConnectorEnds(describing: connector).flatMap { ends -> Value? in
      ends == .end ? nil : .string(ends.word)
    }
    fields["status"] = BadgePreset(describing: connector).map { status in .string(status.word) }
    return .object(fields)
  }

  private static func note(_ note: DiagramNote) -> Value {
    var fields: [String: Value] = [
      "id": .string(note.id.rawValue),
      "text": .string(note.text),
    ]
    fields["about"] = note.pinnedTo.map { target in .string(target.rawValue) }
    return .object(fields)
  }

  /// A Mermaid block: its id, title and text. A figure in another notation also says which.
  private static func block(_ figure: DiagramFigure) -> Value {
    var fields: [String: Value] = [
      "id": .string(figure.id.rawValue),
      "source": .string(figure.source),
    ]
    fields["title"] = text(figure.title)
    if FigurePreset(describing: figure) != .mermaid {
      fields["notation"] = .string(figure.notation.rawValue)
    }
    return .object(fields)
  }

  private static func text(_ text: String) -> Value? {
    text.isEmpty ? nil : .string(text)
  }

  private static func count(
    _ number: Int,
    _ one: String,
    _ many: String,
  ) -> String {
    "\(number) \(number == 1 ? one : many)"
  }
}
