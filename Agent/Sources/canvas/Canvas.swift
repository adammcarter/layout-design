import AgentCLI
import ArgumentParser

/// The `canvas` program: parses its arguments and runs the command they name. A plain
/// `await CanvasCommand.main()` can take the synchronous entry point and never await `run()`,
/// so it parses and dispatches by hand.
@main
struct Canvas {
  static func main() async {
    do {
      try await dispatch(CanvasCommand.parseAsRoot())
    } catch {
      CanvasCommand.exit(withError: error)
    }
  }

  static func dispatch(_ command: any ParsableCommand) async throws {
    var command = command
    if var asynchronous = command as? any AsyncParsableCommand {
      try await asynchronous.run()
    } else {
      try command.run()
    }
  }
}
