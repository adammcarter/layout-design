import CoreDiagram
import CorePresets
import Foundation
import MCP
import Testing
@testable import AgentMCP

struct AgentToolRunnerUpdateEdgeTests {
  @Test
  func `a Mermaid block's id is refused, saying what a block is and that set_mermaid changes it`(
  ) async throws {
    let project = try project(holding: shopWithBlock(), as: "shop")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "update_edge", arguments: [
      "diagram": "shop", "id": "checkout-calls", "label": "calls",
    ])

    #expect(result.isError == true)
    #expect(try text(of: result).contains("checkout-calls is a Mermaid block, not an arrow"))
    #expect(try text(of: result).contains("set_mermaid"))
  }

  @Test
  func `an arrow moved onto a Mermaid block is refused: no arrow joins one`() async throws {
    let project = try project(holding: shopWithBlock(), as: "shop")
    let before = try savedBytes("shop", in: project.url)
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "update_edge", arguments: [
      "diagram": "shop", "id": "web--api", "to": "checkout-calls",
    ])

    #expect(result.isError == true)
    #expect(try text(of: result).contains("checkout-calls is a Mermaid block"))
    #expect(try text(of: result).contains("no arrow or note attaches to it"))
    #expect(try savedBytes("shop", in: project.url) == before)
  }

  @Test
  func `label, tech, status and ends change, and the id stays`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "update_edge", arguments: [
      "diagram": "shop", "id": "web--api", "from": "api", "to": "web", "label": "replies",
      "tech": "gRPC", "status": "changed",
    ])

    #expect(try text(of: result) == "Changed web--api in shop.")
    let edges = try await readout("shop", with: runner)["edges"]
    #expect(edges == [[
      "id": "web--api", "from": "api", "to": "web", "kind": "sync", "label": "replies",
      "tech": "gRPC", "status": "changed",
    ]])
  }

  @Test
  func `only what is given changes: a new kind keeps the label, tech and status`() async throws {
    var start = try shopDiagram()
    var call = try #require(start.connectors.first)
    call.subtitle = "HTTPS"
    BadgePreset.new.apply(to: &call)
    start = try start.applying([.changeConnector(call)])
    let project = try project(holding: start, as: "shop")
    let runner = makeRunner(project: project.url)

    _ = try await runner.run(
      toolName: "update_edge",
      arguments: ["diagram": "shop", "id": "web--api", "kind": "async"],
    )

    let edges = try await readout("shop", with: runner)["edges"]
    #expect(edges == [[
      "id": "web--api", "from": "web", "to": "api", "kind": "async", "label": "orders",
      "tech": "HTTPS", "status": "new",
    ]])
  }

  @Test
  func `an arrow with no label takes a change that touches neither its kind nor its label`(
  ) async throws {
    let unlabelled = try ConnectorPreset.async.makeConnector(
      id: identifier("api--web"),
      from: identifier("api"),
      to: identifier("web"),
      label: "",
      subtitle: "",
    )
    let project = try project(
      holding: shopDiagram().applying([.addConnector(unlabelled)]),
      as: "shop",
    )
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(
      toolName: "update_edge",
      arguments: ["diagram": "shop", "id": "api--web", "status": "new"],
    )

    #expect(result.isError != true)
    #expect(try BadgePreset(describing: #require(savedDiagram("shop", in: project.url).connectors
        .last)) == .new)
  }

  @Test
  func `status existing takes the badge away`() async throws {
    var start = try shopDiagram()
    var call = try #require(start.connectors.first)
    BadgePreset.removed.apply(to: &call)
    start = try start.applying([.changeConnector(call)])
    let project = try project(holding: start, as: "shop")
    let runner = makeRunner(project: project.url)

    _ = try await runner.run(
      toolName: "update_edge",
      arguments: ["diagram": "shop", "id": "web--api", "status": "existing"],
    )

    let saved = try #require(savedDiagram("shop", in: project.url).connectors.first)
    #expect(saved.badge == nil)
    #expect(!saved.isCrossedOut)
  }

  @Test
  func `a plain connector's arrowheads change, and it may take a kind with a label`(
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)
    _ = try await runner.run(toolName: "add_edges", arguments: [
      "diagram": "shop",
      "edges": [["from": "api", "to": "web", "kind": "plain"]],
    ])

    _ = try await runner.run(
      toolName: "update_edge",
      arguments: ["diagram": "shop", "id": "api--web", "arrows": "none"],
    )
    let plain = try await readout("shop", with: runner)["edges"]?.arrayValue?.last
    _ = try await runner.run(
      toolName: "update_edge",
      arguments: ["diagram": "shop", "id": "api--web", "kind": "depends", "label": "needs"],
    )
    let typed = try await readout("shop", with: runner)["edges"]?.arrayValue?.last

    #expect(plain == [
      "id": "api--web",
      "from": "api",
      "to": "web",
      "kind": "plain",
      "arrows": "none",
    ])
    #expect(typed == [
      "id": "api--web", "from": "api", "to": "web", "kind": "depends", "label": "needs",
    ])
  }

  @Test(arguments: [
    (["id": "web--api", "arrows": "both"], "plain"),
    (["id": "web--api", "label": ""], "needs a label"),
    (["id": "api--web", "kind": "sync"], "needs a label"),
    (["id": "web--api", "to": "ghost"], "ghost, which is not in the diagram"),
    (["id": "ghost", "label": "x"], "ghost is not in the diagram"),
    (["id": "api", "label": "x"], "update_node"),
  ] as [([String: Value], String)])
  func `a refused change changes nothing, and names the fix`(
    change: [String: Value],
    fix: String,
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)
    _ = try await runner.run(toolName: "add_edges", arguments: [
      "diagram": "shop",
      "edges": [["from": "api", "to": "web", "kind": "plain"]],
    ])
    let before = try savedBytes("shop", in: project.url)
    var arguments = change
    arguments["diagram"] = "shop"

    let result = try await runner.run(toolName: "update_edge", arguments: arguments)

    #expect(result.isError == true)
    #expect(try text(of: result).contains(fix))
    #expect(try savedBytes("shop", in: project.url) == before)
  }
}
