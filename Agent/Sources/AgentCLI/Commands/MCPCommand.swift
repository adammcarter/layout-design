import AgentMCP
import ArgumentParser

/// `canvas mcp`: serves the diagram tools over MCP on standard input and output.
public struct MCPCommand: AsyncParsableCommand {
  /// The command's name and summary.
  public static let configuration = CommandConfiguration(
    commandName: "mcp",
    abstract: "Serve the diagram tools over MCP on stdin and stdout.",
  )

  /// Creates the command.
  public init() {}

  /// Serves until standard input ends.
  public func run() async throws {
    try await AgentMCPServer(reader: ProcessReaderResolver.current.reader(for: .mcp)).run()
  }
}
