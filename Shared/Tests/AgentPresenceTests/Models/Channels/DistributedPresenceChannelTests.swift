import Foundation
import Testing
@testable import AgentPresence

struct DistributedPresenceChannelTests {
  @Test(.timeLimit(.minutes(1)))
  func `a note sent on the Mac's channel reaches a listener in the same process`(
  ) async throws {
    let channel = DistributedPresenceChannel()
    let heard = channel.messages()
    let message = try workingMessage(agent: sampleAgent(id: UUID().uuidString))

    channel.send(message)

    await confirmation { received in
      for await note in heard where note.agent == message.agent {
        #expect(note == message)
        received()
        break
      }
    }
  }
}
