import MermaidRender
@testable import AgentMCP

/// While it draws its first text, runs a write on the runner it is given, as a second call that
/// arrives while the first waits; then draws as the mock does.
actor ReenteringRenderer: MermaidRendering {
  private let drawn = MockMermaidRenderer()
  private var runner: AgentToolRunner?

  func use(_ runner: AgentToolRunner) {
    self.runner = runner
  }

  func render(
    _ source: String,
    appearance: MermaidAppearance,
  ) async throws(MermaidRenderError) -> MermaidPicture {
    if let runner {
      self.runner = nil
      _ = try? await runner.run(toolName: "add_nodes", arguments: [
        "diagram": "shop", "nodes": [["kind": "queue", "name": "Jobs"]],
      ])
    }
    return try await drawn.render(source, appearance: appearance)
  }
}
