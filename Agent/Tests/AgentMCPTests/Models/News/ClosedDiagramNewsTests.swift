import CoreDiagram
import Foundation
import MCP
import Testing
@testable import AgentMCP

/// What closing a diagram does to the news: the hook and the watcher stop, the seen copy is
/// kept, and opening it again tells what the person changed meanwhile, once.
struct ClosedDiagramNewsTests {
  private let seen = MockSeenDiagrams()

  @Test
  func `reopening a closed diagram tells what the person changed meanwhile, once`(
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: seen)
    _ = try await call(runner, "open_diagram", ["diagram": "shop", "show": false])
    _ = try await call(runner, "close_diagram", ["diagram": "shop"])
    try personEdits("shop", in: project.url) { diagram in
      try diagram.applying([.setTitle("Shop v2")])
    }

    let reopened = try await call(runner, "open_diagram", ["diagram": "shop", "show": false])
    let changes = try await call(runner, "get_changes", ["diagram": "shop"])

    #expect(try text(of: reopened).hasSuffix("\n" + retitled))
    #expect(try text(of: changes) == """
    Nothing new from the person in shop since you last looked. Last told:
    - retitled the diagram "Shop" to "Shop v2"
    """)
    #expect(seen.seenFiles() == [diagramFile("shop", in: project.url)])
  }

  @Test
  func `reopening after several edits tells their net summary`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: seen)
    _ = try await call(runner, "open_diagram", ["diagram": "shop", "show": false])
    _ = try await call(runner, "close_diagram", ["diagram": "shop"])
    try personEdits("shop", in: project.url) { diagram in
      try diagram.applying([.setTitle("Shop v2")])
    }
    try personEdits("shop", in: project.url) { diagram in
      try diagram.applying([.remove(identifier("note-1"))])
    }

    let reopened = try await call(runner, "open_diagram", ["diagram": "shop", "show": false])

    #expect(try text(of: reopened).hasSuffix("""

    The person changed shop since you last looked (now marked seen):
    - retitled the diagram "Shop" to "Shop v2"
    - removed note-1 "Busy"
    """))
  }

  @Test
  func `reopening a diagram nobody changed tells nothing, and get_changes has nothing new`(
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: seen)
    _ = try await call(runner, "open_diagram", ["diagram": "shop", "show": false])
    _ = try await call(runner, "close_diagram", ["diagram": "shop"])

    let reopened = try await call(runner, "open_diagram", ["diagram": "shop", "show": false])
    let changes = try await call(runner, "get_changes", ["diagram": "shop"])

    #expect(try !text(of: reopened).contains("The person changed"))
    #expect(try text(of: changes) == "Nothing new from the person in shop since you last looked.")
  }

  @Test
  func `the agent's own writes before closing never come back as news on reopening`(
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: seen)
    _ = try await call(runner, "open_diagram", ["diagram": "shop", "show": false])
    _ = try await call(runner, "add_nodes", [
      "diagram": "shop", "nodes": [["kind": "queue", "name": "Jobs"]],
    ])
    _ = try await call(runner, "close_diagram", ["diagram": "shop"])

    let reopened = try await call(runner, "open_diagram", ["diagram": "shop", "show": false])
    let changes = try await call(runner, "get_changes", ["diagram": "shop"])

    #expect(try !text(of: reopened).contains("The person changed"))
    #expect(try text(of: changes) == "Nothing new from the person in shop since you last looked.")
  }

  @Test
  func `a closed diagram, closed once or twice, is out of the news and get_changes says reopen it`(
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: seen)
    _ = try await call(runner, "open_diagram", ["diagram": "shop", "show": false])

    let closed = try await call(runner, "close_diagram", ["diagram": "shop"])
    let again = try await call(runner, "close_diagram", ["diagram": "shop"])
    let changes = try await call(runner, "get_changes", ["diagram": "shop"])

    #expect(closed.isError != true)
    #expect(try text(of: closed).hasPrefix("Closed shop"))
    #expect(again.isError != true)
    #expect(try text(of: again) == text(of: closed))
    #expect(seen.seenFiles().isEmpty)
    #expect(seenDiagram("shop", in: project.url) != nil)
    #expect(changes.isError == true)
    #expect(try text(of: changes) == """
    You closed shop; call open_diagram to open it again and hear what the person changed.
    """)
  }

  @Test
  func `closing a diagram never opened leaves it never opened`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: seen)

    let closed = try await call(runner, "close_diagram", ["diagram": "shop"])
    let changes = try await call(runner, "get_changes", ["diagram": "shop"])

    #expect(closed.isError != true)
    #expect(seenDiagram("shop", in: project.url) == nil)
    #expect(try text(of: changes).hasPrefix("You have not opened shop"))
  }

  @Test
  func `a write to a closed diagram tells the person's edits once, and it stays closed`(
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: seen)
    _ = try await call(runner, "open_diagram", ["diagram": "shop", "show": false])
    _ = try await call(runner, "close_diagram", ["diagram": "shop"])
    try personEdits("shop", in: project.url) { diagram in
      try diagram.applying([.setTitle("Shop v2")])
    }

    let write = try await call(runner, "add_nodes", [
      "diagram": "shop", "nodes": [["kind": "queue", "name": "Jobs"]],
    ])
    let stillClosed = seen.seenFiles()
    let reopened = try await call(runner, "open_diagram", ["diagram": "shop", "show": false])

    #expect(try text(of: write) == "Added 1 to shop, with these ids in order: jobs.\n" + retitled)
    #expect(stillClosed.isEmpty)
    #expect(try !text(of: reopened).contains("The person changed"))
  }

  private let retitled = """
  The person changed shop since you last looked (now marked seen):
  - retitled the diagram "Shop" to "Shop v2"
  """

  private func call(
    _ runner: AgentToolRunner,
    _ tool: String,
    _ arguments: [String: Value],
  ) async throws -> CallTool.Result {
    try await runner.run(toolName: tool, arguments: arguments)
  }

  private func seenDiagram(
    _ name: String,
    in project: URL,
  ) -> Diagram? {
    seen.seenDiagram(for: diagramFile(name, in: project))?.diagram
  }
}
