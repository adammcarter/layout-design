import CoreDiagram
import MCP
import Testing
@testable import AgentMCP

/// What a client receives over a transport, not what the source says.
struct AgentMCPServerTests {
  @Test
  func `initialize serves the one version constant, the title and the instructions`() async throws {
    let project = try TemporaryFolder()
    let (server, transport) = try await start(project: project)
    let client = Client(name: "test", version: "0")

    let result = try await client.connect(transport: transport)

    #expect(result.serverInfo.version == AgentMCPServer.version)
    #expect(result.serverInfo.name == "canvas")
    #expect(result.serverInfo.title == AgentMCPServer.title)
    #expect(result.instructions?.contains("Call open_diagram first") == true)
    #expect(result.instructions?.contains("never send positions") == true)
    #expect(result.instructions?.contains("set_mermaid") == true)
    await client.disconnect()
    await server.stop()
  }

  @Test
  func `tools/list serves the catalogue`() async throws {
    let project = try TemporaryFolder()
    let (server, transport) = try await start(project: project)
    let client = Client(name: "test", version: "0")
    _ = try await client.connect(transport: transport)

    let listed = try await client.listTools()

    #expect(listed.tools == AgentToolCatalogue.tools)
    await client.disconnect()
    await server.stop()
  }

  @Test
  func `a malformed call is a JSON-RPC error, and a refused call an answer marked as one`(
  ) async throws {
    let project = try TemporaryFolder()
    let (server, transport) = try await start(project: project)
    let client = Client(name: "test", version: "0")
    _ = try await client.connect(transport: transport)

    let malformed = try await #require(throws: MCPError.self) {
      try await client.callTool(name: "get_diagram", arguments: ["diagram": "plan", "x": 1])
    }
    let refused = try await client.callTool(name: "get_diagram", arguments: ["diagram": "plan"])

    #expect(malformed.code == -32602)
    #expect(refused.isError == true)
    await client.disconnect()
    await server.stop()
  }

  @Test
  func `a server starting clears this reader's seen copies, since a reader id can be reused`(
  ) async throws {
    let project = try TemporaryFolder()
    let seen = MockSeenDiagrams()
    seen.markSeen(Diagram(title: "Old", direction: .down), in: project.url, summary: nil)
    let (clientTransport, serverTransport) = await InMemoryTransport.createConnectedPair()
    let server = AgentMCPServer(runner: makeRunner(project: project.url, seen: seen))
    let serving = Task {
      try await server.run(transport: serverTransport)
    }
    let client = Client(name: "test", version: "0")

    _ = try await client.connect(transport: clientTransport)

    #expect(seen.seenFiles().isEmpty)
    await client.disconnect()
    serving.cancel()
  }

  /// The server, started over one end of an in-memory pair; the other end is for a client.
  private func start(
    project: TemporaryFolder,
  ) async throws -> (Server, InMemoryTransport) {
    let (clientTransport, serverTransport) = await InMemoryTransport.createConnectedPair()
    let server = await AgentMCPServer(runner: makeRunner(project: project.url)).makeServer()
    try await server.start(transport: serverTransport)
    return (server, clientTransport)
  }
}
