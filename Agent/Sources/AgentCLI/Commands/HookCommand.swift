import ArgumentParser

/// `canvas hook`: the hooks Claude Code runs.
public struct HookCommand: ParsableCommand {
  /// The command's name and its hooks.
  public static let configuration = CommandConfiguration(
    commandName: "hook",
    abstract: "Run a Claude Code hook.",
    subcommands: [PromptHookCommand.self],
  )

  /// Creates the command.
  public init() {}
}
