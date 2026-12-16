import AgentMCP
import ArgumentParser
import Foundation

/// `canvas watch`: prints a line whenever the person changes a diagram this session has
/// seen, until the Claude Code process it reads for has gone or it is terminated. Its standard
/// input is never read, so input that is closed, or the null device, does not end it.
public struct WatchCommand: AsyncParsableCommand {
  /// The command's name and summary.
  public static let configuration = CommandConfiguration(
    commandName: "watch",
    abstract: "Print a line whenever the person changes a diagram the agent has seen.",
  )

  /// Creates the command.
  public init() {}

  /// Watches until the reader's process has gone, or for ever when the reader is no process.
  public func run() async {
    let resolver = ProcessReaderResolver.current
    let watcher = DiagramWatcher(
      reader: resolver.reader(for: .watch),
      process: resolver.watchedProcess,
    )
    await watcher.run { line in
      try? FileHandle.standardOutput.write(contentsOf: Data((line + "\n").utf8))
    }
  }
}
