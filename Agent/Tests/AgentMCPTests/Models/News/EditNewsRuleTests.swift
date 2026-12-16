import CoreDiagram
import CoreGeometry
import Foundation
import MCP
import Testing
@testable import AgentMCP

/// The rule for what this reader has seen of a diagram, and so what the person's edits it is
/// told about, once each.
struct EditNewsRuleTests {
  @Test
  func `a person's change to a Mermaid block alone refuses set_diagram, and get_changes tells it`(
  ) async throws {
    let project = try project(holding: shopWithBlock(), as: "shop")
    let runner = makeRunner(project: project.url, seen: seen)
    _ = try await call(runner, "open_diagram", ["diagram": "shop", "show": false])
    try personEdits("shop", in: project.url) { diagram in
      var calls = try #require(diagram.figures.first)
      calls.source = "sequenceDiagram\n  Web->>Pay: charge"
      return try diagram.applying([.changeFigure(calls)])
    }

    let rewrite = try await call(runner, "set_diagram", [
      "diagram": "shop", "title": "Shop", "direction": "down",
      "nodes": [], "edges": [], "notes": [],
    ])
    let first = try await call(runner, "get_changes", ["diagram": "shop"])
    let second = try await call(runner, "get_changes", ["diagram": "shop"])

    #expect(rewrite.isError == true)
    #expect(try text(of: rewrite).contains("get_changes"))
    #expect(try text(of: first) == """
    The person changed shop since you last looked:
    - changed Mermaid block checkout-calls "Checkout calls": new text
    """)
    #expect(try text(of: second).hasPrefix("Nothing new from the person in shop"))
  }

  private let seen = MockSeenDiagrams()

  @Test
  func `a person's edit just before the agent's write is told in the write's answer, once`(
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: seen)
    _ = try await call(runner, "open_diagram", ["diagram": "shop", "show": false])
    try personEdits("shop", in: project.url) { diagram in
      try changingShape("api", in: diagram) { api in
        api.title = "Gateway"
      }
    }

    let write = try await call(runner, "add_nodes", [
      "diagram": "shop", "nodes": [["kind": "queue", "name": "Jobs"]],
    ])
    let changes = try await call(runner, "get_changes", ["diagram": "shop"])

    #expect(write.isError != true)
    #expect(try text(of: write) == """
    Added 1 to shop, with these ids in order: jobs.
    The person changed shop since you last looked (now marked seen):
    - renamed api "API" to "Gateway"
    """)
    #expect(try seenDiagram("shop", in: project.url) == savedDiagram("shop", in: project.url))
    #expect(try savedDiagram("shop", in: project.url).shapes.map(\.id.rawValue) == [
      "shop", "web", "api", "jobs",
    ])
    #expect(try text(of: changes) == """
    Nothing new from the person in shop since you last looked. Last told:
    - renamed api "API" to "Gateway"
    """)
  }

  @Test
  func `the agent's own writes never come back as news`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: seen)
    _ = try await call(runner, "open_diagram", ["diagram": "shop", "show": false])

    let write = try await call(runner, "add_nodes", [
      "diagram": "shop", "nodes": [["kind": "queue", "name": "Jobs"]],
    ])
    let changes = try await call(runner, "get_changes", ["diagram": "shop"])

    #expect(try text(of: write) == "Added 1 to shop, with these ids in order: jobs.")
    #expect(try text(of: changes) == "Nothing new from the person in shop since you last looked.")
    #expect(try seenDiagram("shop", in: project.url) == savedDiagram("shop", in: project.url))
  }

  @Test
  func `get_changes tells the person's edits since this reader last saw them, then marks them seen`(
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: seen)
    _ = try await call(runner, "open_diagram", ["diagram": "shop", "show": false])
    try personEdits("shop", in: project.url) { diagram in
      try diagram.applying([.remove(identifier("api"))])
    }

    let first = try await call(runner, "get_changes", ["diagram": "shop"])
    let second = try await call(runner, "get_changes", ["diagram": "shop"])

    #expect(first.isError != true)
    #expect(try text(of: first) == """
    The person changed shop since you last looked:
    - removed service api "API" and its 1 arrow and 1 note
    """)
    #expect(try text(of: second) == """
    Nothing new from the person in shop since you last looked. Last told:
    - removed service api "API" and its 1 arrow and 1 note
    """)
    #expect(try seenDiagram("shop", in: project.url) == savedDiagram("shop", in: project.url))
  }

  @Test(arguments: ["get_diagram", "get_picture"])
  func `reading or picturing a diagram marks it seen as read then, telling the person's edits once`(
    tool: String,
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: seen)
    _ = try await call(runner, "open_diagram", ["diagram": "shop", "show": false])
    try personEdits("shop", in: project.url) { diagram in
      try diagram.applying([.setTitle("Shop v2")])
    }

    let first = try await call(runner, tool, ["diagram": "shop"])
    let second = try await call(runner, tool, ["diagram": "shop"])
    let changes = try await call(runner, "get_changes", ["diagram": "shop"])

    #expect(seenDiagram("shop", in: project.url)?.title == "Shop v2")
    #expect(try texts(of: first).joined(separator: "\n").contains(retitled))
    #expect(try !texts(of: second).joined().contains("The person changed"))
    #expect(try text(of: changes) == """
    Nothing new from the person in shop since you last looked. Last told:
    - retitled the diagram "Shop" to "Shop v2"
    """)
  }

  @Test
  func `get_diagram tells the person's unseen edits after the diagram's JSON`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: seen)
    _ = try await call(runner, "open_diagram", ["diagram": "shop", "show": false])
    try personEdits("shop", in: project.url) { diagram in
      try diagram.applying([.setTitle("Shop v2")])
    }

    let read = try await call(runner, "get_diagram", ["diagram": "shop"])

    let json = try DiagramReadout.json(of: savedDiagram("shop", in: project.url))
    #expect(try texts(of: read) == [json + "\n" + retitled])
  }

  @Test
  func `get_picture tells the person's unseen edits in a text block after the picture's line`(
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: seen)
    _ = try await call(runner, "open_diagram", ["diagram": "shop", "show": false])
    try personEdits("shop", in: project.url) { diagram in
      try diagram.applying([.setTitle("Shop v2")])
    }

    let picture = try await call(runner, "get_picture", ["diagram": "shop"])

    #expect(image(of: picture) != nil)
    #expect(try texts(of: picture).count == 2)
    #expect(try texts(of: picture).first?.hasPrefix("The whole of shop, ") == true)
    #expect(try texts(of: picture).last == retitled)
  }

  @Test(arguments: ["get_diagram", "get_picture"])
  func `reading or picturing a diagram this reader never saw tells nothing`(
    tool: String,
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: seen)

    let result = try await call(runner, tool, ["diagram": "shop"])

    #expect(result.isError != true)
    #expect(try texts(of: result).count == 1)
    #expect(try !text(of: result).contains("The person changed"))
    #expect(seenDiagram("shop", in: project.url) != nil)
  }

  @Test
  func `a diagram this reader never opened has no news: writes work, get_changes says open it`(
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: seen)

    let write = try await call(runner, "add_nodes", [
      "diagram": "shop", "nodes": [["kind": "queue", "name": "Jobs"]],
    ])
    let changes = try await call(runner, "get_changes", ["diagram": "shop"])

    #expect(try text(of: write) == "Added 1 to shop, with these ids in order: jobs.")
    #expect(seenDiagram("shop", in: project.url) == nil)
    #expect(changes.isError == true)
    #expect(try text(of: changes).contains("open_diagram"))
  }

  @Test
  func `set_diagram is refused while the person has edits this reader has not seen`(
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: seen)
    _ = try await call(runner, "open_diagram", ["diagram": "shop", "show": false])
    try personEdits("shop", in: project.url) { diagram in
      try diagram.applying([.setTitle("Shop v2")])
    }
    let before = try savedBytes("shop", in: project.url)

    let refused = try await call(runner, "set_diagram", rewrite)
    let bytesAfterRefusal = try savedBytes("shop", in: project.url)
    _ = try await call(runner, "get_changes", ["diagram": "shop"])
    let accepted = try await call(runner, "set_diagram", rewrite)

    #expect(refused.isError == true)
    #expect(try text(of: refused).hasPrefix("Refused, and nothing changed"))
    #expect(try text(of: refused).contains("get_changes"))
    #expect(bytesAfterRefusal == before)
    #expect(accepted.isError != true)
    #expect(try savedDiagram("shop", in: project.url).shapes.map(\.id.rawValue) == ["jobs"])
  }

  @Test
  func `set_diagram on a diagram this reader never opened is not refused`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: seen)

    let accepted = try await call(runner, "set_diagram", rewrite)

    #expect(accepted.isError != true)
    #expect(seenDiagram("shop", in: project.url) == nil)
  }

  @Test
  func `a layout-only change by the app is not news`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: seen)
    _ = try await call(runner, "open_diagram", ["diagram": "shop", "show": false])
    try personEdits("shop", in: project.url) { diagram in
      try diagram.applying([
        .move(
          identifier("web"),
          to: DiagramPosition(point: Point(x: 10, y: 20), isPlacedByPerson: false),
        ),
      ])
    }

    let changes = try await call(runner, "get_changes", ["diagram": "shop"])
    let refusedOrNot = try await call(runner, "set_diagram", rewrite)

    #expect(try text(of: changes) == "Nothing new from the person in shop since you last looked.")
    #expect(refusedOrNot.isError != true)
  }

  private let retitled = """
  The person changed shop since you last looked (now marked seen):
  - retitled the diagram "Shop" to "Shop v2"
  """

  private let rewrite: [String: Value] = [
    "diagram": "shop", "title": "Shop", "direction": "down",
    "nodes": [["kind": "queue", "name": "Jobs"]], "edges": [], "notes": [],
  ]

  private func call(
    _ runner: AgentToolRunner,
    _ tool: String,
    _ arguments: [String: Value],
  ) async throws -> CallTool.Result {
    try await runner.run(toolName: tool, arguments: arguments)
  }

  /// The texts of a result's text blocks, in order.
  private func texts(of result: CallTool.Result) throws -> [String] {
    result.content.compactMap { content -> String? in
      guard case let .text(text, _, _) = content else {
        return nil
      }

      return text
    }
  }

  private func seenDiagram(
    _ name: String,
    in project: URL,
  ) -> Diagram? {
    seen.seenDiagram(for: diagramFile(name, in: project))?.diagram
  }
}
