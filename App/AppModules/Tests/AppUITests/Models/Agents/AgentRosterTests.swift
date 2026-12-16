import AgentPresence
import Testing
@testable import AppUI

/// The rules that keep the list of connected agents: a note adds or refreshes, leaving,
/// silence and a gone process remove, and the list never passes its limit.
struct AgentRosterTests {
  @Test(arguments: [PresenceMessage.Kind.here, .working, .idle])
  func `a note from a new agent adds it with its name, process and diagrams`(
    kind: PresenceMessage.Kind,
  ) throws {
    var roster = AgentRoster()

    try roster.hear(PresenceSample.message(kind: kind), at: .zero)

    let agent = try #require(roster.agents.first)
    #expect(roster.agents.count == 1)
    #expect(agent.id == "agent-1")
    #expect(agent.name == "Claude Code")
    #expect(agent.processIdentifier == 42)
    #expect(agent.diagrams == [PresenceSample.fingerprint("shop")])
  }

  @Test
  func `a second note refreshes its agent instead of adding another`() throws {
    var roster = AgentRoster()
    try roster.hear(PresenceSample.message(), at: .zero)

    try roster.hear(
      PresenceSample.message(name: "Renamed", diagrams: [PresenceSample.fingerprint("plan")]),
      at: .seconds(5),
    )

    #expect(roster.agents.count == 1)
    #expect(roster.agents.first?.name == "Renamed")
    #expect(roster.agents.first?.diagrams == [PresenceSample.fingerprint("plan")])
    #expect(roster.agents.first?.lastHeard == .seconds(5))
  }

  @Test
  func `leaving removes its agent and no other`() throws {
    var roster = AgentRoster()
    try roster.hear(PresenceSample.message(id: "a"), at: .zero)
    try roster.hear(PresenceSample.message(id: "b"), at: .zero)

    try roster.hear(PresenceSample.message(id: "a", kind: .leaving), at: .seconds(1))
    try roster.hear(PresenceSample.message(id: "never-seen", kind: .leaving), at: .seconds(1))

    #expect(roster.agents.map(\.id) == ["b"])
  }

  @Test(arguments: [
    (Duration.milliseconds(11999), true),
    (Duration.seconds(12), false),
    (Duration.seconds(60), false),
  ])
  func `an agent not heard from for 12 seconds is removed`(
    after silence: Duration,
    isKept: Bool,
  ) throws {
    var roster = AgentRoster()
    try roster.hear(PresenceSample.message(), at: .seconds(3))

    roster.sweep(at: .seconds(3) + silence) { _ in
      true
    }

    #expect(roster.agents.isEmpty == !isKept)
  }

  @Test
  func `a note keeps its agent past the silence that would have removed it`() throws {
    var roster = AgentRoster()
    try roster.hear(PresenceSample.message(), at: .zero)
    try roster.hear(PresenceSample.message(), at: .seconds(10))

    roster.sweep(at: .seconds(15)) { _ in
      true
    }

    #expect(roster.agents.count == 1)
  }

  @Test
  func `an agent whose process has gone is removed at the next sweep`() throws {
    var roster = AgentRoster()
    try roster.hear(PresenceSample.message(id: "gone", processIdentifier: 7), at: .zero)
    try roster.hear(PresenceSample.message(id: "here", processIdentifier: 8), at: .zero)

    roster.sweep(at: .seconds(1)) { processIdentifier in
      processIdentifier != 7
    }

    #expect(roster.agents.map(\.id) == ["here"])
  }

  @Test
  func `past 20 agents the one silent longest goes`() throws {
    var roster = AgentRoster()
    for index in 0 ..< AgentRoster.maximumCount {
      try roster.hear(PresenceSample.message(id: "agent-\(index)"), at: .seconds(index))
    }
    try roster.hear(PresenceSample.message(id: "agent-0"), at: .seconds(30))

    try roster.hear(PresenceSample.message(id: "newest"), at: .seconds(31))

    #expect(roster.agents.count == 20)
    #expect(!roster.agents.contains { $0.id == "agent-1" })
    #expect(roster.agents.contains { $0.id == "agent-0" })
    #expect(roster.agents.last?.id == "newest")
  }

  @Test
  func `the agents showing a diagram are those that have it open, in connection order`(
  ) throws {
    var roster = AgentRoster()
    let shop = PresenceSample.fingerprint("shop")
    let plan = PresenceSample.fingerprint("plan")
    try roster.hear(PresenceSample.message(id: "a", diagrams: [plan, shop]), at: .zero)
    try roster.hear(PresenceSample.message(id: "b", diagrams: [plan]), at: .zero)
    try roster.hear(PresenceSample.message(id: "c", diagrams: [shop]), at: .zero)

    #expect(roster.agents(showing: shop).map(\.id) == ["a", "c"])
    #expect(roster.agents(showing: PresenceSample.fingerprint("other")).isEmpty)
  }

  @Test
  func `a working note gives its agent the activity, running`() throws {
    var roster = AgentRoster()
    let activity = try PresenceSample.activity(tool: "update_node", items: ["storefront"])

    try roster.hear(PresenceSample.working(activity), at: .seconds(2))

    let shown = try #require(roster.agents.first?.activity)
    #expect(shown.diagram == PresenceSample.fingerprint("shop"))
    #expect(shown.tool == "update_node")
    #expect(shown.items == ["storefront"])
    #expect(shown.ended == nil)
  }

  @Test
  func `a newer working note replaces the activity at once`() throws {
    var roster = AgentRoster()
    try roster.hear(PresenceSample.working(PresenceSample.activity(tool: "add_nodes")), at: .zero)
    try roster.hear(PresenceSample.message(kind: .idle), at: .seconds(1))

    try roster.hear(
      PresenceSample.working(PresenceSample.activity(tool: "get_diagram")),
      at: .milliseconds(1100),
    )

    #expect(roster.agents.first?.activity?.tool == "get_diagram")
    #expect(roster.agents.first?.activity?.ended == nil)
  }

  @Test(arguments: [
    (Duration.milliseconds(2999), true),
    (Duration.seconds(3), false),
    (Duration.seconds(10), false),
  ])
  func `what an agent last did stays shown for 3 seconds after its idle note`(
    after wait: Duration,
    isShown: Bool,
  ) throws {
    var roster = AgentRoster()
    try roster.hear(PresenceSample.working(PresenceSample.activity()), at: .seconds(1))
    try roster.hear(PresenceSample.message(kind: .idle), at: .seconds(2))

    roster.sweep(at: .seconds(2) + wait) { _ in
      true
    }

    #expect(roster.agents.count == 1)
    #expect((roster.agents.first?.activity != nil) == isShown)
  }

  @Test
  func `a running activity is never cleared by the sweep`() throws {
    var roster = AgentRoster()
    try roster.hear(PresenceSample.working(PresenceSample.activity()), at: .zero)
    try roster.hear(PresenceSample.message(kind: .here), at: .seconds(5))

    roster.sweep(at: .seconds(9)) { _ in
      true
    }

    #expect(roster.agents.first?.activity?.ended == nil)
  }

  @Test
  func `a heartbeat keeps an activity that runs or is inside its 3 seconds`() throws {
    var roster = AgentRoster()
    let activity = try PresenceSample.activity(tool: "set_diagram")
    try roster.hear(PresenceSample.working(activity), at: .zero)

    try roster.hear(PresenceSample.message(kind: .here), at: .milliseconds(10))
    #expect(roster.agents.first?.activity?.tool == "set_diagram")
    #expect(roster.agents.first?.activity?.ended == nil)

    try roster.hear(PresenceSample.message(kind: .idle), at: .milliseconds(20))
    try roster.hear(PresenceSample.message(kind: .here), at: .seconds(2))
    #expect(roster.agents.first?.activity?.tool == "set_diagram")
    #expect(roster.agents.first?.activity?.ended == .milliseconds(20))
  }

  @Test
  func `a heartbeat after the 3 seconds leaves the agent idle`() throws {
    var roster = AgentRoster()
    try roster.hear(PresenceSample.working(PresenceSample.activity()), at: .zero)
    try roster.hear(PresenceSample.message(kind: .idle), at: .seconds(1))

    try roster.hear(PresenceSample.message(kind: .here), at: .seconds(4))

    #expect(roster.agents.first?.activity == nil)
  }

  @Test
  func `a second idle note does not stretch the 3 seconds`() throws {
    var roster = AgentRoster()
    try roster.hear(PresenceSample.working(PresenceSample.activity()), at: .zero)
    try roster.hear(PresenceSample.message(kind: .idle), at: .seconds(1))
    try roster.hear(PresenceSample.message(kind: .idle), at: .seconds(3))

    roster.sweep(at: .seconds(4)) { _ in
      true
    }

    #expect(roster.agents.first?.activity == nil)
  }

  @Test(arguments: [PresenceMessage.Kind.here, .idle])
  func `an agent first heard without working has no activity`(kind: PresenceMessage.Kind) throws {
    var roster = AgentRoster()

    try roster.hear(PresenceSample.message(kind: kind), at: .zero)

    #expect(roster.agents.first?.activity == nil)
  }
}
