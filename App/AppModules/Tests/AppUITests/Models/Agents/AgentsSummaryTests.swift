import AgentPresence
import Testing
@testable import AppUI

/// What a window's agents button says and shows for the agents connected to its diagram.
struct AgentsSummaryTests {
  @Test(arguments: [
    ([String](), "No agents connected", false),
    (["Claude Code"], "Claude Code is connected", true),
    (["Claude Code", "Codex"], "2 agents connected", true),
  ])
  func `the label and the filled look follow how many agents are connected`(
    names: [String],
    label: String,
    isConnected: Bool,
  ) throws {
    let agents = try Self.agents(named: names)

    let summary = AgentsSummary(agents: agents)

    #expect(summary.label == label)
    #expect(summary.isConnected == isConnected)
  }

  @Test
  func `the list names the agents in connection order, a repeated name numbered`() throws {
    let agents = try Self.agents(named: ["Claude Code", "Codex", "Claude Code", "Claude Code"])

    let summary = AgentsSummary(agents: agents)

    #expect(summary.names == ["Claude Code", "Codex", "Claude Code 2", "Claude Code 3"])
  }

  @Test
  func `each row has the numbered name and what the agent is doing on this diagram`(
  ) throws {
    var roster = AgentRoster()
    try roster.hear(PresenceSample.message(id: "a"), at: .zero)
    try roster.hear(
      PresenceSample.message(
        id: "b",
        kind: .working,
        activity: PresenceSample.activity(tool: "update_node", items: ["storefront", "ghost"]),
      ),
      at: .zero,
    )
    try roster.hear(
      PresenceSample.message(
        id: "c",
        name: "Codex",
        kind: .working,
        activity: PresenceSample.activity(tool: "get_diagram", diagram: "plan"),
      ),
      at: .zero,
    )

    let summary = AgentsSummary(
      agents: roster.agents,
      showing: PresenceSample.fingerprint("shop"),
    ) { identifier in
      identifier == "storefront" ? "Storefront" : nil
    }

    #expect(summary.rows == [
      AgentsSummaryRow(name: "Claude Code", status: "Idle"),
      AgentsSummaryRow(name: "Claude Code 2", status: "Changing Storefront"),
      AgentsSummaryRow(name: "Codex", status: "Idle"),
    ])
    #expect(summary.names == ["Claude Code", "Claude Code 2", "Codex"])
  }

  @Test
  func `without a diagram or a lookup every row is idle and names stay as they were`(
  ) throws {
    var roster = AgentRoster()
    try roster.hear(PresenceSample.working(PresenceSample.activity()), at: .zero)

    let summary = AgentsSummary(agents: roster.agents)

    #expect(summary.rows == [AgentsSummaryRow(name: "Claude Code", status: "Idle")])
    #expect(summary.label == "Claude Code is connected")
  }

  /// Agents of the names, connected in order.
  private static func agents(named names: [String]) throws -> [ConnectedAgent] {
    var roster = AgentRoster()
    for (index, name) in names.enumerated() {
      try roster.hear(PresenceSample.message(id: "agent-\(index)", name: name), at: .zero)
    }
    return roster.agents
  }
}
