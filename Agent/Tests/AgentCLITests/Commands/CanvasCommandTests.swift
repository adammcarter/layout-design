import AgentMCP
import ArgumentParser
import Testing
@testable import AgentCLI

struct CanvasCommandTests {
  @Test
  func `--version reports the version the server serves`() {
    #expect(CanvasCommand.configuration.version == AgentMCPServer.version)
  }

  @Test
  func `mcp, hook and watch are the verbs`() {
    let names = CanvasCommand.configuration.subcommands.map { command in
      command.configuration.commandName ?? ""
    }

    #expect(names == ["mcp", "hook", "watch"])
  }

  @Test
  func `canvas mcp parses into the command that serves MCP`() throws {
    let command = try CanvasCommand.parseAsRoot(["mcp"])

    #expect(command is MCPCommand)
  }

  @Test
  func `canvas hook prompt parses into the prompt hook`() throws {
    let command = try CanvasCommand.parseAsRoot(["hook", "prompt"])

    #expect(command is PromptHookCommand)
  }

  @Test
  func `canvas watch parses into the watcher`() throws {
    let command = try CanvasCommand.parseAsRoot(["watch"])

    #expect(command is WatchCommand)
  }
}
