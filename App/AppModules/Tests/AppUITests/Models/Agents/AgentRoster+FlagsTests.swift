import AgentPresence
import CanvasRender
import CoreDiagram
import Testing
@testable import AppUI

/// The flags a window shows: each agent working on the window's diagram, on the items its
/// activity names that the diagram holds, an arrow standing for its two ends, until the
/// activity has lingered its 3 seconds.
struct AgentRosterFlagsTests {
  private static let shop = PresenceSample.fingerprint("shop")

  /// A roster with one agent of the id and name working on the items of the diagram.
  private static func roster(
    working items: [String],
    on diagram: String = "shop",
    id: String = "agent-1",
    name: String = "Claude Code",
    into roster: AgentRoster = AgentRoster(),
    at time: Duration = .zero,
  ) throws -> AgentRoster {
    var roster = roster
    try roster.hear(
      PresenceSample.message(
        id: id,
        name: name,
        kind: .working,
        activity: PresenceSample.activity(items: items, diagram: diagram),
      ),
      at: time,
    )
    return roster
  }

  private static func ids(_ names: [String]) throws -> Set<ItemIdentifier> {
    try Set(names.map(ChangeDiagrams.identifier))
  }

  @Test(arguments: [
    (["web"], ["web"]),
    (["web--bank"], ["web", "bank"]),
    (["gone", "bank"], ["bank"]),
    (["web", "web--bank"], ["web", "bank"]),
  ])
  func `a flag is on each item of the activity the diagram holds, an arrow on its ends`(
    items: [String],
    flagged: [String],
  ) throws {
    let roster = try Self.roster(working: items)

    let flags = try roster.flags(showing: Self.shop, in: ChangeDiagrams.shop())

    #expect(try flags == [
      AgentFlag(agent: "agent-1", name: "Claude Code", color: .purple, items: Self.ids(flagged)),
    ])
  }

  @Test(arguments: [[String](), ["gone"], ["gone--away"]])
  func `no flag when the diagram holds none of the items`(items: [String]) throws {
    let roster = try Self.roster(working: items)

    let flags = try roster.flags(showing: Self.shop, in: ChangeDiagrams.shop())

    #expect(flags.isEmpty)
  }

  @Test
  func `an agent working on another diagram shows no flag here`() throws {
    var roster = try Self.roster(working: ["web"], on: "plan")
    try roster.hear(
      PresenceSample.message(
        kind: .here,
        diagrams: [Self.shop, PresenceSample.fingerprint("plan")],
      ),
      at: .seconds(1),
    )

    let flags = try roster.flags(showing: Self.shop, in: ChangeDiagrams.shop())

    #expect(flags.isEmpty)
  }

  @Test(arguments: [
    (Duration.seconds(1), true),
    (Duration.milliseconds(3999), true),
    (Duration.seconds(4), false),
  ])
  func `a flag stays while the call runs and for 3 seconds after, then goes`(
    sweptAt time: Duration,
    isShown: Bool,
  ) throws {
    var roster = try Self.roster(working: ["web"])
    try roster.hear(PresenceSample.message(kind: .idle), at: .seconds(1))

    roster.sweep(at: time) { _ in
      true
    }

    let flags = try roster.flags(showing: Self.shop, in: ChangeDiagrams.shop())
    #expect(flags.isEmpty == !isShown)
  }

  @Test
  func `an agent that leaves takes its flag with it`() throws {
    var roster = try Self.roster(working: ["web"])

    try roster.hear(PresenceSample.message(kind: .leaving), at: .seconds(1))

    #expect(try roster.flags(showing: Self.shop, in: ChangeDiagrams.shop()).isEmpty)
  }

  @Test
  func `each agent's flag has its colour and its name as the popover numbers it`() throws {
    let first = try Self.roster(working: ["web"])
    let both = try Self.roster(working: ["bank"], id: "agent-2", into: first)

    let flags = try both.flags(showing: Self.shop, in: ChangeDiagrams.shop())

    #expect(try flags == [
      AgentFlag(agent: "agent-1", name: "Claude Code", color: .purple, items: Self.ids(["web"])),
      AgentFlag(
        agent: "agent-2",
        name: "Claude Code 2",
        color: .orange,
        items: Self.ids(["bank"]),
      ),
    ])
  }
}
