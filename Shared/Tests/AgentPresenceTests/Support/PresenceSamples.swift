import Foundation
import Testing
@testable import AgentPresence

/// A fingerprint for a made-up file of the name.
func fingerprint(_ name: String) -> DiagramFingerprint {
  DiagramFingerprint(fileURL: URL(fileURLWithPath: "/nonexistent/diagrams/\(name).diagram"))
}

/// An agent for tests; fails the test when the limits refuse it.
func sampleAgent(
  id: String = "agent-1",
  name: String = "Claude Code",
) throws -> PresenceAgent {
  try #require(PresenceAgent(id: id, name: name, processIdentifier: 42))
}

/// A working note for tests; fails the test when the limits refuse it.
func workingMessage(
  agent: PresenceAgent,
  items: [String] = ["orders", "web--api"],
) throws -> PresenceMessage {
  let activity = try #require(PresenceActivity(
    diagram: fingerprint("shop"),
    tool: "add_nodes",
    items: items,
  ))
  return try #require(PresenceMessage(
    agent: agent,
    sequence: 3,
    kind: .working,
    diagrams: [fingerprint("shop"), fingerprint("plan")],
    activity: activity,
  ))
}
