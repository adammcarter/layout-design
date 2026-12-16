import AgentPresence
import Foundation
import Testing

/// Agents' notes for tests, as the agent's tool would send them.
enum PresenceSample {
  /// The fingerprint of a made-up diagram of the name.
  static func fingerprint(_ name: String) -> DiagramFingerprint {
    DiagramFingerprint(fileURL: URL(fileURLWithPath: "/nonexistent/diagrams/\(name).diagram"))
  }

  /// A note from an agent; fails the test when the limits refuse it.
  static func message(
    id: String = "agent-1",
    name: String = "Claude Code",
    processIdentifier: Int32 = 42,
    kind: PresenceMessage.Kind = .here,
    diagrams: [DiagramFingerprint] = [fingerprint("shop")],
    activity given: PresenceActivity? = nil,
  ) throws -> PresenceMessage {
    let agent = try #require(PresenceAgent(
      id: id,
      name: name,
      processIdentifier: processIdentifier,
    ))
    var activity: PresenceActivity?
    if kind == .working {
      activity = try given ?? Self.activity()
    }
    return try #require(PresenceMessage(
      agent: agent,
      sequence: 1,
      kind: kind,
      diagrams: diagrams,
      activity: activity,
    ))
  }

  /// What an agent is doing; fails the test when the limits refuse it.
  static func activity(
    tool: String = "add_nodes",
    items: [String] = [],
    diagram: String = "shop",
  ) throws -> PresenceActivity {
    try #require(PresenceActivity(diagram: fingerprint(diagram), tool: tool, items: items))
  }

  /// A `working` note running the activity.
  static func working(_ activity: PresenceActivity) throws -> PresenceMessage {
    try message(kind: .working, activity: activity)
  }
}
