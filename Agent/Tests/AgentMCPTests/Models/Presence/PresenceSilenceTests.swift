import AgentPresence
import DiagramFiles
import Foundation
import Testing
@testable import AgentMCP

/// The hook and the watcher never tell the app anything: run for real beside a listener on the
/// Mac's channel, only the test's own closing note arrives from this process.
@Suite(.timeLimit(.minutes(1)))
struct PresenceSilenceTests {
  @Test
  func `the prompt hook and the watcher send no notes`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let seen = MockSeenDiagrams()
    try seen.markSeen(shopDiagram(), in: diagramFile("shop", in: project.url), summary: nil)
    try personEdits("shop", in: project.url) { diagram in
      try diagram.applying([.setTitle("Shop v2")])
    }
    let channel = DistributedPresenceChannel()
    let heard = channel.messages()
    let pid = ProcessInfo.processInfo.processIdentifier
    let agent = try #require(PresenceAgent(
      id: UUID().uuidString,
      name: "test",
      processIdentifier: pid,
    ))
    let closing = try #require(PresenceMessage(
      agent: agent,
      sequence: 1,
      kind: .leaving,
      diagrams: [],
      activity: nil,
    ))

    PromptHook(seen: seen, files: CoordinatedDiagramFile()).run { _ in
      // The hook's words are not under test.
    }
    await DiagramWatcher(
      seen: seen,
      files: CoordinatedDiagramFile(),
      dates: FileModificationDates(),
      clock: CountingClock(sleeps: 3),
    ).run { _ in
      // The watcher's words are not under test.
    }
    channel.send(closing)

    var fromHere: [PresenceMessage] = []
    for await note in heard where note.agent.processIdentifier == pid {
      fromHere.append(note)
      if note.agent == closing.agent {
        break
      }
    }
    #expect(fromHere == [closing])
  }
}
