import CoreDiagram
import CorePresets
import Foundation
import MCP
import Testing
@testable import AgentMCP

struct AgentToolRunnerAddEdgesTests {
  @Test(arguments: [("web", "checkout-calls"), ("checkout-calls", "api")])
  func `an arrow to or from a Mermaid block is refused: no arrow joins one`(
    from: String,
    to: String,
  ) async throws {
    let project = try project(holding: shopWithBlock(), as: "shop")
    let before = try savedBytes("shop", in: project.url)
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "add_edges", arguments: [
      "diagram": "shop",
      "edges": [["from": .string(from), "to": .string(to), "kind": "sync", "label": "calls"]],
    ])

    #expect(result.isError == true)
    #expect(try text(of: result).contains("checkout-calls is a Mermaid block"))
    #expect(try text(of: result).contains("no arrow or note attaches to it"))
    #expect(try text(of: result).contains("set_mermaid"))
    #expect(try savedBytes("shop", in: project.url) == before)
  }

  @Test
  func `adds arrows with ids made from their ends, and answers the ids in order`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "add_edges", arguments: [
      "diagram": "shop",
      "edges": [
        ["from": "web", "to": "api", "kind": "async", "label": "events"],
        ["from": "api", "to": "web", "kind": "plain"],
        ["from": "web", "to": "api", "kind": "sync", "label": "again"],
      ],
    ])

    let saved = try savedDiagram("shop", in: project.url)
    #expect(result.isError != true)
    #expect(try text(of: result) == """
    Added 3 to shop, with these ids in order: web--api-2, api--web, web--api-3.
    """)
    #expect(saved.connectors.map(\.id.rawValue) == [
      "web--api",
      "web--api-2",
      "api--web",
      "web--api-3",
    ])
  }

  @Test
  func `what add_edges saves reads back through get_diagram in the same words`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)

    _ = try await runner.run(toolName: "add_edges", arguments: [
      "diagram": "shop",
      "edges": [
        [
          "from": "web", "to": "api", "kind": "data", "label": "rows", "tech": "HTTPS",
          "status": "new",
        ],
        ["from": "api", "to": "web", "kind": "plain", "arrows": "both", "status": "removed"],
        ["from": "shop", "to": "api", "kind": "plain", "label": "holds", "arrows": "none"],
        ["from": "api", "to": "shop", "kind": "depends", "label": "needs", "status": "existing"],
      ],
    ])

    let edges = try await readout("shop", with: runner)["edges"]
    #expect(edges == [
      ["id": "web--api", "from": "web", "to": "api", "kind": "sync", "label": "orders"],
      [
        "id": "web--api-2", "from": "web", "to": "api", "kind": "data", "label": "rows",
        "tech": "HTTPS", "status": "new",
      ],
      [
        "id": "api--web", "from": "api", "to": "web", "kind": "plain", "arrows": "both",
        "status": "removed",
      ],
      [
        "id": "shop--api", "from": "shop", "to": "api", "kind": "plain", "label": "holds",
        "arrows": "none",
      ],
      ["id": "api--shop", "from": "api", "to": "shop", "kind": "depends", "label": "needs"],
    ])
  }

  @Test(arguments: [
    (["from": "web", "to": "api", "kind": "sync"], "needs a label"),
    (["from": "web", "to": "api", "kind": "async", "label": "  "], "needs a label"),
    (["from": "web", "to": "api", "kind": "data", "label": "rows", "arrows": "both"], "plain"),
    (["from": "web", "to": "ghost", "kind": "plain"], "ghost, which is not in the diagram"),
    (["from": "web", "to": "note-1", "kind": "plain"], "which is not a box"),
    (["from": "Web App", "to": "api", "kind": "plain"], "send its id as get_diagram lists it"),
  ] as [([String: Value], String)])
  func `one refused arrow refuses the whole call, with a sentence naming the fix`(
    refused: [String: Value],
    fix: String,
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)
    let before = try savedBytes("shop", in: project.url)

    let result = try await runner.run(toolName: "add_edges", arguments: [
      "diagram": "shop",
      "edges": [
        ["from": "api", "to": "web", "kind": "async", "label": "done"],
        .object(refused),
      ],
    ])

    #expect(result.isError == true)
    #expect(try text(of: result).contains(fix))
    #expect(try savedBytes("shop", in: project.url) == before)
  }

  @Test
  func `an empty list adds nothing, and says so`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(
      toolName: "add_edges",
      arguments: ["diagram": "shop", "edges": []],
    )

    #expect(try text(of: result) == "Added nothing: edges was empty.")
  }
}
