import Foundation
import MCP
import Testing
@testable import AgentMCP

struct AgentToolRunnerTests {
  @Test
  func `an unknown tool is a JSON-RPC error`() async throws {
    let project = try TemporaryFolder()
    let runner = makeRunner(project: project.url)

    let error = try await #require(throws: MCPError.self) {
      try await runner.run(toolName: "get_photo", arguments: ["diagram": "plan"])
    }

    #expect(error.code == -32602)
    #expect(error.localizedDescription.contains("Unknown tool: get_photo"))
  }

  /// A tool advertised with no case in the runner would answer "Unknown tool"; calling every
  /// advertised name is the only way to see that.
  @Test
  func `every advertised tool is handled`() async throws {
    let project = try TemporaryFolder()
    let runner = makeRunner(project: project.url)

    for tool in AgentToolCatalogue.tools {
      do {
        _ = try await runner.run(toolName: tool.name, arguments: [:])
      } catch {
        #expect(!error.localizedDescription.contains("Unknown tool"), "\(tool.name)")
      }
    }
  }

  @Test
  func `arguments that break the tool's schema are a JSON-RPC error, and nothing is made`(
  ) async throws {
    let project = try TemporaryFolder()
    let runner = makeRunner(project: project.url)

    let error = try await #require(throws: MCPError.self) {
      try await runner.run(
        toolName: "open_diagram",
        arguments: ["diagram": "plan", "show": false, "position": "top"],
      )
    }

    #expect(error.code == -32602)
    #expect(error.localizedDescription.contains("\"position\""))
    #expect(!FileManager.default.fileExists(atPath: diagramFile("plan", in: project.url).path))
  }
}
