import Testing
@testable import AgentPresence

/// The in-memory double keeps the channel's promise: what is sent is heard, in order.
struct InMemoryPresenceChannelTests {
  @Test
  func `notes sent are heard in the order they were sent`() async throws {
    let channel = InMemoryPresenceChannel()
    let agent = try sampleAgent()
    let notes = try [PresenceMessage.Kind.here, .idle, .leaving].enumerated()
      .map { sequence, kind in
        try #require(PresenceMessage(
          agent: agent,
          sequence: sequence,
          kind: kind,
          diagrams: [],
          activity: nil,
        ))
      }

    for note in notes {
      channel.send(note)
    }
    channel.finish()

    var heard: [PresenceMessage] = []
    for await note in channel.messages() {
      heard.append(note)
    }
    #expect(heard == notes)
  }
}
