import CoreDiagram
import CoreGeometry
import CorePresets
import Foundation
import MCP
import Testing
@testable import AgentMCP

struct AgentToolRunnerUpdateNodeTests {
  @Test
  func `a Mermaid block's id is refused, saying what a block is and that set_mermaid changes it`(
  ) async throws {
    let project = try project(holding: shopWithBlock(), as: "shop")
    let before = try savedBytes("shop", in: project.url)
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "update_node", arguments: [
      "diagram": "shop", "id": "checkout-calls", "name": "Calls",
    ])

    #expect(result.isError == true)
    #expect(try text(of: result).contains("checkout-calls is a Mermaid block, not a box"))
    #expect(try text(of: result).contains("drawn whole from Mermaid text"))
    #expect(try text(of: result).contains("set_mermaid"))
    #expect(try savedBytes("shop", in: project.url) == before)
  }

  @Test
  func `a rename keeps the id, the saved place and size, and everything not given`() async throws {
    let placed = DiagramPosition(point: Point(x: 400, y: 120), isPlacedByPerson: true)
    let start = try shopDiagram().applying([
      .move(identifier("api"), to: placed),
      .resize(identifier("api"), to: Size(width: 220, height: 90)),
    ])
    let project = try project(holding: start, as: "shop")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(
      toolName: "update_node",
      arguments: ["diagram": "shop", "id": "api", "name": "Orders API"],
    )

    var expected = try #require(start.shapes.first { $0.id.rawValue == "api" })
    expected.title = "Orders API"
    let saved = try savedDiagram("shop", in: project.url)
    #expect(result.isError != true)
    #expect(try text(of: result) == "Changed api in shop.")
    #expect(saved.shapes.first { $0.id.rawValue == "api" } == expected)
    #expect(saved.connectors == start.connectors)
    #expect(saved.notes.map(\.text) == ["Busy"])
  }

  @Test
  func `kind, tech, description and status change, and read back in the same words`(
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)

    _ = try await runner.run(toolName: "update_node", arguments: [
      "diagram": "shop", "id": "api", "kind": "datastore", "tech": "Postgres",
      "description": "Every order", "status": "changed",
    ])

    let nodes = try await readout("shop", with: runner)["nodes"]
    #expect(nodes?.arrayValue?[2] == [
      "id": "api", "kind": "datastore", "name": "API", "tech": "Postgres",
      "description": "Every order", "parent": "shop", "status": "changed",
    ])
  }

  @Test
  func `status existing takes the badge away, and is never read back`() async throws {
    var start = try shopDiagram()
    var api = try #require(start.shapes.first { $0.id.rawValue == "api" })
    BadgePreset.removed.apply(to: &api)
    start = try start.applying([.changeShape(api)])
    let project = try project(holding: start, as: "shop")
    let runner = makeRunner(project: project.url)

    _ = try await runner.run(
      toolName: "update_node",
      arguments: ["diagram": "shop", "id": "api", "status": "existing"],
    )

    let saved = try #require(savedDiagram("shop", in: project.url).shapes.last)
    #expect(saved.badge == nil)
    #expect(!saved.isCrossedOut)
    let nodes = try await readout("shop", with: runner)["nodes"]
    #expect(nodes?.arrayValue?[2].objectValue?["status"] == nil)
  }

  @Test
  func `a plain shape with a tech takes a change that touches neither its kind nor its tech`(
  ) async throws {
    var step = try ShapePreset.rectangle.makeShape(
      id: identifier("step"),
      title: "Step",
      subtitle: "",
      detail: "",
      container: nil,
    )
    step.subtitle = "Swift"
    let project = try project(holding: shopDiagram().applying([.addShape(step)]), as: "shop")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(
      toolName: "update_node",
      arguments: ["diagram": "shop", "id": "step", "name": "First step"],
    )

    #expect(result.isError != true)
    #expect(try savedDiagram("shop", in: project.url).shapes.last?.title == "First step")
  }

  @Test(arguments: [Value.null, ""])
  func `parent null or empty takes a box out of its group`(parent: Value) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(
      toolName: "update_node",
      arguments: ["diagram": "shop", "id": "web", "parent": parent],
    )

    #expect(result.isError != true)
    #expect(try savedDiagram("shop", in: project.url).shapes[1].container == nil)
  }

  @Test
  func `a parent moves a box into another group`() async throws {
    let infra = try ShapePreset.group.makeShape(
      id: identifier("infra"),
      title: "Infra",
      subtitle: "",
      detail: "",
      container: nil,
    )
    let project = try project(
      holding: shopDiagram().applying([.addShape(infra)]),
      as: "shop",
    )
    let runner = makeRunner(project: project.url)

    _ = try await runner.run(
      toolName: "update_node",
      arguments: ["diagram": "shop", "id": "api", "parent": "infra"],
    )

    #expect(try savedDiagram("shop", in: project.url).shapes[2].container == identifier("infra"))
  }

  @Test
  func `a plain shape's colour changes, and keeps it when its kind changes`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)
    _ = try await runner.run(toolName: "add_nodes", arguments: [
      "diagram": "shop",
      "nodes": [["kind": "ellipse", "name": "Start", "color": "green"]],
    ])

    _ = try await runner.run(
      toolName: "update_node",
      arguments: ["diagram": "shop", "id": "start", "color": "blue"],
    )
    _ = try await runner.run(
      toolName: "update_node",
      arguments: ["diagram": "shop", "id": "start", "kind": "diamond"],
    )

    let nodes = try await readout("shop", with: runner)["nodes"]
    #expect(nodes?.arrayValue?.last == [
      "id": "start", "kind": "diamond", "name": "Start", "color": "blue",
    ])
  }

  @Test
  func `a box that becomes a plain shape may drop its tech in the same call`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(
      toolName: "update_node",
      arguments: ["diagram": "shop", "id": "api", "kind": "rounded", "tech": ""],
    )

    #expect(result.isError != true)
    let nodes = try await readout("shop", with: runner)["nodes"]
    #expect(nodes?.arrayValue?[2] == [
      "id": "api",
      "kind": "rounded",
      "name": "API",
      "parent": "shop",
    ])
  }

  @Test(arguments: [
    (["id": "api", "color": "red"], "Leave color out"),
    (["id": "api", "kind": "rectangle"], "tech"),
    (["id": "start", "tech": "Swift"], "tech"),
    (["id": "api", "parent": "web"], "not a group"),
    (["id": "ghost", "name": "Ghost"], "ghost is not in the diagram"),
    (["id": "web--api", "name": "Calls"], "update_edge"),
    (["id": "note-1", "name": "Calm"], "add_note"),
  ] as [([String: Value], String)])
  func `a refused change changes nothing, and names the fix`(
    change: [String: Value],
    fix: String,
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)
    _ = try await runner.run(toolName: "add_nodes", arguments: [
      "diagram": "shop",
      "nodes": [["kind": "ellipse", "name": "Start"]],
    ])
    let before = try savedBytes("shop", in: project.url)
    var arguments = change
    arguments["diagram"] = "shop"

    let result = try await runner.run(toolName: "update_node", arguments: arguments)

    #expect(result.isError == true)
    #expect(try text(of: result).contains(fix))
    #expect(try savedBytes("shop", in: project.url) == before)
  }

  @Test
  func `a change to what is already there says so and writes nothing`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)
    let before = try savedBytes("shop", in: project.url)

    let result = try await runner.run(
      toolName: "update_node",
      arguments: ["diagram": "shop", "id": "api", "name": "API"],
    )

    #expect(result.isError != true)
    #expect(try text(of: result) == "api already had those values; nothing changed.")
    #expect(try savedBytes("shop", in: project.url) == before)
  }
}
