import Foundation
import MCP
import MermaidRender
import Testing
@testable import AgentMCP

/// The real renderer starts a web view, so it is made only when a text is first drawn: never
/// for a call that draws no Mermaid block, and once for the server's life.
@MainActor
struct LazyMermaidRendererTests {
  @Test
  func `nothing is made until the first text is drawn, and then only once`() async throws {
    let factory = RendererFactory()
    let lazy = LazyMermaidRenderer {
      factory.make()
    }

    let before = factory.made
    _ = try await lazy.render(sequenceText, appearance: .light)
    _ = try await lazy.render("graph TD\n  A --> B", appearance: .light)

    #expect(before == 0)
    #expect(factory.made == 1)
    #expect(factory.renderer.sources == [sequenceText, "graph TD\n  A --> B"])
  }

  @Test
  func `a server makes its renderer at the first Mermaid block, never before`() async throws {
    let factory = RendererFactory()
    let project = try TemporaryFolder()
    let runner = makeRunner(project: project.url, renderer: LazyMermaidRenderer {
      factory.make()
    })

    _ = try await runner.run(toolName: "open_diagram", arguments: [
      "diagram": "plan", "show": false,
    ])
    _ = try await runner.run(toolName: "add_nodes", arguments: [
      "diagram": "plan", "nodes": [["kind": "service", "name": "API"]],
    ])
    _ = try await runner.run(toolName: "get_diagram", arguments: ["diagram": "plan"])
    _ = try await runner.run(toolName: "get_picture", arguments: ["diagram": "plan"])
    _ = try await runner.run(toolName: "get_changes", arguments: ["diagram": "plan"])
    let beforeBlock = factory.made
    _ = try await runner.run(toolName: "set_mermaid", arguments: [
      "diagram": "plan", "source": .string(sequenceText),
    ])
    _ = try await runner.run(toolName: "set_mermaid", arguments: [
      "diagram": "plan", "source": "graph TD\n  A --> B",
    ])
    _ = try await runner.run(toolName: "get_picture", arguments: ["diagram": "plan"])

    #expect(beforeBlock == 0)
    #expect(factory.made == 1)
  }
}

/// Makes a mock renderer and counts how often it was asked to.
@MainActor
private final class RendererFactory {
  let renderer = MockMermaidRenderer()
  private(set) var made = 0

  func make() -> any MermaidRendering {
    made += 1
    return renderer
  }
}
