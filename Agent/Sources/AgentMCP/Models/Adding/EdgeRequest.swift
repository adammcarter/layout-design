import CoreDiagram
import CorePresets
import MCP

/// One arrow add_edges or set_diagram was asked for, in the agent's words, checked against the
/// rules a schema cannot say. The tech is the connector's subtitle, as a box's tech is its
/// shape's.
struct EdgeRequest: Equatable {
  let from: String
  let to: String
  let preset: ConnectorPreset
  let label: String
  let tech: String
  let status: BadgePreset?
  let ends: ConnectorEnds?

  init(_ fields: [String: Value]) throws(EdgeRefusal) {
    from = fields["from"]?.stringValue ?? ""
    to = fields["to"]?.stringValue ?? ""
    label = fields["label"]?.stringValue ?? ""
    tech = fields["tech"]?.stringValue ?? ""

    do throws(PresetError) {
      preset = try ConnectorPreset(word: fields["kind"]?.stringValue ?? "")
      status = try fields["status"]?.stringValue.flatMap(StatusWord.badge(for:))
      ends = try fields["arrows"]?.stringValue.map(ConnectorEnds.init(word:))
    } catch {
      throw .unknownWord(error)
    }

    try EdgeRefusal.check(
      kind: preset,
      label: label,
      hasArrows: ends != nil,
      from: from,
      to: to,
    )
  }

  /// The id the arrow gets in the diagram: its ends joined, free in the diagram.
  func identifier(in diagram: Diagram) throws(DiagramError) -> ItemIdentifier {
    try diagram.newConnectorIdentifier(
      from: ItemIdentifier(validating: from),
      to: ItemIdentifier(validating: to),
    )
  }

  /// The connector the arrow stands for, in its kind's look, with its status and arrowheads.
  func makeConnector(id: ItemIdentifier) throws(DiagramError) -> DiagramConnector {
    var connector = try preset.makeConnector(
      id: id,
      from: ItemIdentifier(validating: from),
      to: ItemIdentifier(validating: to),
      label: label,
      subtitle: tech,
    )
    StatusWord.apply(status, to: &connector)
    ends?.apply(to: &connector)
    return connector
  }
}
