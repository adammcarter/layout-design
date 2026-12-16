import AgentPresence
import CanvasRender
import CoreDiagram
import Testing
@testable import AppUI

/// Who a change from outside belongs to as it lands: the one standing activity that names an
/// item, else the only agent standing, else nobody.
struct AgentRosterOwnersTests {
  private static let shop = PresenceSample.fingerprint("shop")
  private static let first = ChangeOwner(agent: "a", name: "Claude Code", color: .purple)
  private static let second = ChangeOwner(agent: "b", name: "Claude Code 2", color: .orange)

  /// A roster with each agent, by id, working on the items, all heard at the start.
  private static func roster(_ work: [(String, [String])]) throws -> AgentRoster {
    var roster = AgentRoster()
    for (id, items) in work {
      try roster.hear(
        PresenceSample.message(
          id: id,
          kind: .working,
          activity: PresenceSample.activity(items: items),
        ),
        at: .zero,
      )
    }
    return roster
  }

  private static func owners(
    of names: [String],
    in roster: AgentRoster,
    at time: Duration = .seconds(1),
  ) throws -> [ItemIdentifier: ChangeOwner] {
    try roster.owners(
      of: Set(names.map(ChangeDiagrams.identifier)),
      showing: shop,
      in: ChangeDiagrams.shop(),
      at: time,
    )
  }

  @Test
  func `with one agent standing every item of the change is its, named or not`() throws {
    let roster = try Self.roster([("a", ["web"])])

    let owners = try Self.owners(of: ["web", "bank", "gone"], in: roster)

    #expect(try owners == [
      ChangeDiagrams.identifier("web"): Self.first,
      ChangeDiagrams.identifier("bank"): Self.first,
      ChangeDiagrams.identifier("gone"): Self.first,
    ])
  }

  /// Two agents' named items, the item a change touched and the agent it belongs to, if any.
  struct Case: Sendable, CustomTestStringConvertible {
    let first: [String]
    let second: [String]
    let item: String
    let owner: String?

    var testDescription: String {
      "\(first) and \(second): \(item) is \(owner ?? "nobody")'s"
    }
  }

  @Test(arguments: [
    Case(first: ["web"], second: ["bank"], item: "web", owner: "a"),
    Case(first: ["web"], second: ["bank"], item: "bank", owner: "b"),
    Case(first: ["web"], second: ["web"], item: "web", owner: nil),
    Case(first: ["web"], second: ["web"], item: "bank", owner: nil),
    Case(first: ["web--bank"], second: ["gone"], item: "bank", owner: "a"),
    Case(first: ["gone"], second: ["new-box"], item: "new-box", owner: "b"),
  ])
  func `with two agents standing an item is the one naming it, else nobody's`(
    given: Case,
  ) throws {
    let roster = try Self.roster([("a", given.first), ("b", given.second)])

    let owners = try Self.owners(of: [given.item], in: roster)

    #expect(try owners[ChangeDiagrams.identifier(given.item)]?.agent == given.owner)
  }

  @Test
  func `each owner carries its agent's numbered name and colour`() throws {
    let roster = try Self.roster([("a", ["web"]), ("b", ["bank"])])

    let owners = try Self.owners(of: ["bank"], in: roster)

    #expect(try owners[ChangeDiagrams.identifier("bank")] == Self.second)
  }

  @Test(arguments: [
    (Duration.seconds(2), true),
    (Duration.milliseconds(3999), true),
    (Duration.seconds(4), false),
  ])
  func `an activity stands until 3 seconds after its call ends`(
    landing time: Duration,
    isOwned: Bool,
  ) throws {
    var roster = try Self.roster([("a", ["web"])])
    try roster.hear(PresenceSample.message(id: "a", kind: .idle), at: .seconds(1))

    let owners = try Self.owners(of: ["web"], in: roster, at: time)

    #expect(owners.isEmpty == !isOwned)
  }

  @Test
  func `an agent only here, or working on another diagram, owns nothing`() throws {
    var roster = AgentRoster()
    try roster.hear(PresenceSample.message(id: "here"), at: .zero)
    try roster.hear(
      PresenceSample.message(
        id: "elsewhere",
        kind: .working,
        activity: PresenceSample.activity(items: ["web"], diagram: "plan"),
      ),
      at: .zero,
    )

    #expect(try Self.owners(of: ["web"], in: roster).isEmpty)
  }
}
