import AgentMCP
import ArgumentParser

/// The `canvas` command: the agent's way to a diagram. `--version` reports the same constant
/// the MCP server serves at `initialize`.
public struct CanvasCommand: AsyncParsableCommand {
  /// The command's name, version and subcommands.
  public static let configuration = CommandConfiguration(
    commandName: "canvas",
    abstract: "Draw diagrams that a person sees and edits in the Mac app.",
    version: AgentMCPServer.version,
    subcommands: [MCPCommand.self, HookCommand.self, WatchCommand.self],
  )

  /// Creates the command.
  public init() {}
}
