import Foundation
import Testing
@testable import AgentPresence

struct PresenceMessageTests {
  @Test
  func `a note survives the trip through JSON`() throws {
    let message = try workingMessage(agent: sampleAgent())

    let json = try #require(message.encodedJSON())

    #expect(PresenceMessage(json: json) == message)
  }

  @Test(arguments: [PresenceMessage.Kind.here, .idle, .leaving])
  func `a note with no activity survives the trip through JSON`(
    kind: PresenceMessage.Kind,
  ) throws {
    let message = try #require(PresenceMessage(
      agent: sampleAgent(),
      sequence: 0,
      kind: kind,
      diagrams: [],
      activity: nil,
    ))

    #expect(PresenceMessage(json: message.encodedJSON() ?? "") == message)
  }

  @Test(arguments: [
    (String(repeating: "a", count: 64), String(repeating: "n", count: 60), true),
    (String(repeating: "a", count: 65), "Claude Code", false),
    ("agent-1", String(repeating: "n", count: 61), false),
    ("", "Claude Code", false),
    ("agent-1", "", false),
  ])
  func `an agent's id and name are held to their limits`(
    id: String,
    name: String,
    isMade: Bool,
  ) {
    #expect((PresenceAgent(id: id, name: name, processIdentifier: 1) != nil) == isMade)
  }

  @Test(arguments: [
    (String(repeating: "t", count: 40), 50, 120, true),
    (String(repeating: "t", count: 41), 1, 1, false),
    ("add_nodes", 51, 1, false),
    ("add_nodes", 1, 121, false),
    ("add_nodes", 1, 0, false),
    ("", 1, 1, false),
  ])
  func `an activity's tool and items are held to their limits`(
    tool: String,
    itemCount: Int,
    itemLength: Int,
    isMade: Bool,
  ) {
    let items = Array(repeating: String(repeating: "i", count: itemLength), count: itemCount)

    let activity = PresenceActivity(diagram: fingerprint("shop"), tool: tool, items: items)

    #expect((activity != nil) == isMade)
  }

  @Test(arguments: [(20, true), (21, false)])
  func `a note names at most 20 diagrams`(
    count: Int,
    isMade: Bool,
  ) throws {
    let diagrams = (0 ..< count).map { number in
      fingerprint("d\(number)")
    }

    let message = try PresenceMessage(
      agent: sampleAgent(),
      sequence: 1,
      kind: .here,
      diagrams: diagrams,
      activity: nil,
    )

    #expect((message != nil) == isMade)
  }

  @Test
  func `a note over 16 KB of JSON is refused, though each field is within its limit`(
  ) throws {
    let wide = String(repeating: "😀", count: 120)
    let activity = try #require(PresenceActivity(
      diagram: fingerprint("shop"),
      tool: "add_nodes",
      items: Array(repeating: wide, count: 50),
    ))

    let message = try PresenceMessage(
      agent: sampleAgent(),
      sequence: 1,
      kind: .working,
      diagrams: [],
      activity: activity,
    )

    #expect(message == nil)
  }

  @Test
  func `an activity goes with working and only with working`() throws {
    let activity = try #require(PresenceActivity(
      diagram: fingerprint("shop"),
      tool: "add_nodes",
      items: [],
    ))
    let agent = try sampleAgent()

    #expect(PresenceMessage(agent: agent, sequence: 1, kind: .working, diagrams: [], activity: nil)
      == nil)
    #expect(PresenceMessage(
      agent: agent,
      sequence: 1,
      kind: .idle,
      diagrams: [],
      activity: activity,
    )
      == nil)
    #expect(PresenceMessage(agent: agent, sequence: -1, kind: .here, diagrams: [], activity: nil)
      == nil)
  }

  @Test
  func `the hand-written note decodes when no limit is passed`() {
    #expect(PresenceMessage(json: PresenceBreach.plainNote) != nil)
  }

  @Test(arguments: PresenceBreach.plainNotes)
  func `the breach helpers make a note that decodes when no limit is passed`(json: String) {
    #expect(PresenceMessage(json: json) != nil)
  }

  @Test(arguments: PresenceBreach.allCases)
  func `decoding refuses a note over any limit`(breach: PresenceBreach) {
    #expect(PresenceMessage(json: breach.json) == nil)
  }

  @Test(arguments: [
    "",
    "not json",
    "{}",
    "[1, 2, 3]",
    #"{"agent":{"id":"a","name":"n","processIdentifier":1},"diagrams":[],"kind":"dancing","#
      + #""sequence":1}"#,
    #"{"agent":{"id":"a","name":"n"},"diagrams":[],"kind":"here","sequence":1}"#,
  ])
  func `decoding skips garbage`(json: String) {
    #expect(PresenceMessage(json: json) == nil)
  }

  @Test
  func `a well-formed note decodes from JSON written by hand`() throws {
    let json = #"{"agent":{"id":"a","name":"Claude Code","processIdentifier":7},"#
      + #""diagrams":[],"kind":"here","sequence":1}"#

    let message = try #require(PresenceMessage(json: json))

    #expect(message.agent.name == "Claude Code")
    #expect(message.kind == .here)
  }
}
