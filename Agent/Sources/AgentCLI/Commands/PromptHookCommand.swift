import AgentMCP
import ArgumentParser
import Foundation

/// `canvas hook prompt`: prints what the person changed in the diagrams this session has
/// seen, as context for the prompt, and marks them seen. It reads the hook's input to its end
/// and does not need it. It never fails: anything that goes wrong prints nothing.
public struct PromptHookCommand: ParsableCommand {
  /// The command's name and summary.
  public static let configuration = CommandConfiguration(
    commandName: "prompt",
    abstract: "Print the person's edits since the agent last looked, as prompt context.",
  )

  /// Creates the command.
  public init() {}

  /// Prints each diagram's news on standard output.
  public func run() {
    _ = try? FileHandle.standardInput.readToEnd()
    PromptHook(reader: ProcessReaderResolver.current.reader(for: .hook)).run { block in
      try? FileHandle.standardOutput.write(contentsOf: Data((block + "\n").utf8))
    }
  }
}
