import AgentPresence
import MCP
import Testing
@testable import AgentMCP

/// The live notes as a real client's calls through the server produce them.
@Suite(.timeLimit(.minutes(1)))
struct AgentMCPServerPresenceTests {
  @Test
  func `initialize, open_diagram and add_nodes say here, here, working and idle, in order`(
  ) async throws {
    let project = try TemporaryFolder()
    let channel = InMemoryPresenceChannel()
    let (client, serving) = try await connect(project: project, channel: channel)
    var heard = channel.messages().makeAsyncIterator()

    _ = try await client.callTool(
      name: "open_diagram",
      arguments: ["diagram": "shop", "show": false],
    )
    _ = try await client.callTool(
      name: "add_nodes",
      arguments: ["diagram": "shop", "nodes": [["name": "Orders", "kind": "service"]]],
    )

    var notes: [PresenceMessage] = []
    for _ in 0 ..< 4 {
      try await notes.append(#require(heard.next()))
    }
    #expect(notes.map(\.kind) == [.here, .here, .working, .idle])
    #expect(notes.first?.agent.name == "Claude Code")
    #expect(notes[1].diagrams.count == 1)
    #expect(notes[2].activity?.tool == "add_nodes")
    #expect(notes[2].activity?.items == ["orders"])
    #expect(notes.map(\.sequence) == [1, 2, 3, 4])
    await client.disconnect()
    serving.cancel()
  }

  @Test
  func `the server's run ending says leaving`() async throws {
    let project = try TemporaryFolder()
    let channel = InMemoryPresenceChannel()
    let (client, serving) = try await connect(project: project, channel: channel)
    var heard = channel.messages().makeAsyncIterator()

    await client.disconnect()
    try await serving.value

    let first = await heard.next()
    let last = await heard.next()
    #expect(first?.kind == .here)
    #expect(last?.kind == .leaving)
  }

  @Test
  func `a call the server refuses as malformed still ends with idle`() async throws {
    let project = try TemporaryFolder()
    let channel = InMemoryPresenceChannel()
    let (client, serving) = try await connect(project: project, channel: channel)
    var heard = channel.messages().makeAsyncIterator()

    await #expect(throws: MCPError.self) {
      try await client.callTool(name: "get_diagram", arguments: ["diagram": "shop", "x": 1])
    }

    var notes: [PresenceMessage] = []
    for _ in 0 ..< 3 {
      try await notes.append(#require(heard.next()))
    }
    #expect(notes.map(\.kind) == [.here, .working, .idle])
    await client.disconnect()
    serving.cancel()
  }

  /// A client named as Claude Code names itself, connected to a server that reports to the
  /// channel on a clock that never beats.
  private func connect(
    project: TemporaryFolder,
    channel: InMemoryPresenceChannel,
  ) async throws -> (Client, Task<Void, any Error>) {
    let (clientTransport, serverTransport) = await InMemoryTransport.createConnectedPair()
    let server = AgentMCPServer(
      runner: makeRunner(project: project.url),
      presence: PresenceReporter(sender: channel, clock: SteppingClock()),
    )
    let serving = Task {
      try await server.run(transport: serverTransport)
    }
    let client = Client(name: "claude-code", version: "2.1", title: "Claude Code")
    _ = try await client.connect(transport: clientTransport)
    return (client, serving)
  }
}
