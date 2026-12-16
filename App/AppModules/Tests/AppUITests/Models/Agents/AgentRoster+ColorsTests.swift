import AgentPresence
import CanvasRender
import Testing
@testable import AppUI

/// The colour each agent's flag takes: handed out in the order agents connect, kept while the
/// agent stays, a freed colour given next, and round again past five.
struct AgentRosterColorsTests {
  private static let order: [AgentFlag.Color] = [.purple, .orange, .pink, .green, .teal]

  /// A roster that heard the agents connect, in order.
  private static func roster(connecting ids: [String]) throws -> AgentRoster {
    var roster = AgentRoster()
    for id in ids {
      try roster.hear(PresenceSample.message(id: id), at: .zero)
    }
    return roster
  }

  @Test
  func `agents take purple, orange, pink, green and teal in the order they connect`() throws {
    let roster = try Self.roster(connecting: ["a", "b", "c", "d", "e"])

    #expect(roster.agents.map(\.color) == Self.order)
  }

  @Test(arguments: [
    (6, AgentFlag.Color.purple),
    (7, .orange),
    (11, .purple),
  ])
  func `past five agents the colours go round again`(
    count: Int,
    last: AgentFlag.Color,
  ) throws {
    let ids = (1 ... count).map { number in
      "agent-\(number)"
    }
    let roster = try Self.roster(connecting: ids)

    #expect(roster.agents.last?.color == last)
  }

  @Test
  func `an agent keeps its colour through its notes, its work and the sweep`() throws {
    var roster = try Self.roster(connecting: ["a", "b"])

    try roster.hear(
      PresenceSample.message(id: "b", kind: .working, activity: PresenceSample.activity()),
      at: .seconds(1),
    )
    try roster.hear(PresenceSample.message(id: "b", kind: .idle), at: .seconds(2))
    try roster.hear(PresenceSample.message(id: "a", kind: .leaving), at: .seconds(2))
    roster.sweep(at: .seconds(6)) { _ in
      true
    }

    #expect(roster.agents.map(\.id) == ["b"])
    #expect(roster.agents.first?.color == .orange)
  }

  @Test(arguments: [
    ("a", AgentFlag.Color.purple),
    ("b", .orange),
    ("c", .pink),
  ])
  func `a colour freed by an agent leaving is the next one given`(
    leaving: String,
    freed: AgentFlag.Color,
  ) throws {
    var roster = try Self.roster(connecting: ["a", "b", "c"])
    try roster.hear(PresenceSample.message(id: leaving, kind: .leaving), at: .seconds(1))

    try roster.hear(PresenceSample.message(id: "new"), at: .seconds(2))

    #expect(roster.agents.last?.color == freed)
  }

  @Test
  func `a colour freed by an agent gone silent is the next one given`() throws {
    var roster = try Self.roster(connecting: ["a"])
    try roster.hear(PresenceSample.message(id: "b"), at: .seconds(10))
    roster.sweep(at: .seconds(13)) { _ in
      true
    }

    try roster.hear(PresenceSample.message(id: "new"), at: .seconds(14))

    #expect(roster.agents.map(\.color) == [.orange, .purple])
  }
}
