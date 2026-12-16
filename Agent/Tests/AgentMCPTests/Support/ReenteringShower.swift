import Foundation
@testable import AgentMCP

/// While it shows a file, runs another tool on the runner it is given, as a second call that
/// arrives while the first waits.
actor ReenteringShower: DiagramShowing {
  private var runner: AgentToolRunner?

  func use(_ runner: AgentToolRunner) {
    self.runner = runner
  }

  func show(_: URL) async throws(DiagramShowingError) {
    _ = try? await runner?.run(toolName: "list_diagrams", arguments: [:])
  }
}
