import CoreDiagram
import CorePresets
import MCP

/// The fields update_edge was given for one arrow, in the agent's words. A field left out keeps
/// its value, and the arrow keeps its id, even when its ends change.
struct EdgeChange: Equatable {
  let identifier: String
  let from: ItemIdentifier?
  let to: ItemIdentifier?
  let preset: ConnectorPreset?
  let label: String?
  let tech: String?

  /// The new badge: nil when not given, `.some(nil)` for existing, which is none.
  let status: BadgePreset??
  let ends: ConnectorEnds?

  init(_ arguments: ToolArguments) throws(AgentToolError) {
    identifier = arguments.string("id") ?? ""
    label = arguments.string("label")
    tech = arguments.string("tech")

    do throws(PresetError) {
      preset = try arguments.string("kind").map(ConnectorPreset.init(word:))
      status = try arguments.string("status").map(StatusWord.badge(for:))
      ends = try arguments.string("arrows").map(ConnectorEnds.init(word:))
    } catch {
      throw .edgeRefused(.unknownWord(error))
    }

    do throws(DiagramError) {
      from = try arguments.string("from").map(ItemIdentifier.init(validating:))
      to = try arguments.string("to").map(ItemIdentifier.init(validating:))
    } catch {
      throw .editRefused(error)
    }
  }

  /// The arrow with the change made, checked against what its kind takes. A new kind keeps
  /// the label, tech and status, and sets the arrowheads to its own.
  func apply(to original: DiagramConnector) throws(EdgeRefusal) -> DiagramConnector {
    var connector = original
    if let preset, preset != Self.kind(of: original) {
      preset.apply(to: &connector)
    }

    if let from {
      connector.from = from
    }
    if let to {
      connector.to = to
    }
    if let label {
      connector.label = label
    }
    if let tech {
      connector.subtitle = tech
    }
    if let status {
      StatusWord.apply(status, to: &connector)
    }
    ends?.apply(to: &connector)

    // A call that touches neither the kind nor the label leaves a missing label alone.
    let isLabelChecked = preset != nil || label != nil
    try EdgeRefusal.check(
      kind: Self.kind(of: connector),
      label: isLabelChecked ? connector.label : nil,
      hasArrows: ends != nil,
      from: connector.from.rawValue,
      to: connector.to.rawValue,
    )
    return connector
  }

  private static func kind(of connector: DiagramConnector) -> ConnectorPreset {
    ConnectorPreset(describing: connector) ?? .plain
  }
}
