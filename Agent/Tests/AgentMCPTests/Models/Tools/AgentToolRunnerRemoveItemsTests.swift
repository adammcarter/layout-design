import CoreDiagram
import CoreGeometry
import Foundation
import MCP
import Testing
@testable import AgentMCP

struct AgentToolRunnerRemoveItemsTests {
  @Test
  func `a Mermaid block is removed by its id, and nothing else goes with it`() async throws {
    let project = try project(holding: shopWithBlock(), as: "shop")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "remove_items", arguments: [
      "diagram": "shop", "ids": ["checkout-calls"],
    ])

    let saved = try savedDiagram("shop", in: project.url)
    #expect(try text(of: result) == "Removed from shop: checkout-calls.")
    #expect(saved.figures.isEmpty)
    #expect(try saved.shapes.map(\.id) == shopDiagram().shapes.map(\.id))
    #expect(try saved.connectors.map(\.id) == shopDiagram().connectors.map(\.id))
  }

  @Test
  func `a removed box takes its arrows and their notes, and the answer says so`() async throws {
    let project = try project(holding: shopWithNoteOnArrow(), as: "shop")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(
      toolName: "remove_items",
      arguments: ["diagram": "shop", "ids": ["api"]],
    )

    let saved = try savedDiagram("shop", in: project.url)
    #expect(result.isError != true)
    #expect(try text(of: result) == """
    Removed from shop: api, and with it the arrow web--api and the notes note-1, note-2.
    """)
    #expect(saved.shapes.map(\.id.rawValue) == ["shop", "web"])
    #expect(saved.connectors.isEmpty)
    #expect(saved.notes.isEmpty)
    let readBack = try await readout("shop", with: runner)
    #expect(readBack["nodes"] == [
      ["id": "shop", "kind": "group", "name": "Shop"],
      ["id": "web", "kind": "client", "name": "Web", "parent": "shop"],
    ])
    #expect(readBack["edges"] == [])
    #expect(readBack["notes"] == [])
  }

  @Test
  func `a removed group keeps what it held`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(
      toolName: "remove_items",
      arguments: ["diagram": "shop", "ids": ["shop"]],
    )

    let saved = try savedDiagram("shop", in: project.url)
    #expect(try text(of: result) == "Removed from shop: shop, a group; what it held stays.")
    #expect(saved.shapes.map(\.id.rawValue) == ["web", "api"])
    #expect(saved.shapes.allSatisfy { $0.container == nil })
    #expect(saved.connectors.count == 1)
  }

  @Test
  func `a box and its own arrow named together are both removed, each told once`(
  ) async throws {
    let project = try project(holding: shopWithNoteOnArrow(), as: "shop")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(
      toolName: "remove_items",
      arguments: ["diagram": "shop", "ids": ["api", "web--api", "api"]],
    )

    #expect(try text(of: result) == """
    Removed from shop: api, and with it the notes note-1, note-2; web--api.
    """)
    #expect(try savedDiagram("shop", in: project.url).connectors.isEmpty)
  }

  @Test
  func `an id not in the diagram refuses the whole call, naming it`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)
    let before = try savedBytes("shop", in: project.url)

    let result = try await runner.run(
      toolName: "remove_items",
      arguments: ["diagram": "shop", "ids": ["note-1", "ghost", "gone"]],
    )

    #expect(result.isError == true)
    #expect(try text(of: result).contains("ghost, gone"))
    #expect(try text(of: result).contains("get_diagram"))
    #expect(try savedBytes("shop", in: project.url) == before)
  }

  @Test
  func `nothing left behind moves`() async throws {
    let person = DiagramPosition(point: Point(x: 700, y: 30), isPlacedByPerson: true)
    let start = try shopDiagram().applying([.move(identifier("web"), to: person)])
    let project = try project(holding: start, as: "shop")
    let runner = makeRunner(project: project.url)

    _ = try await runner.run(
      toolName: "remove_items",
      arguments: ["diagram": "shop", "ids": ["note-1"]],
    )

    let saved = try savedDiagram("shop", in: project.url)
    #expect(saved.shapes.first { $0.id.rawValue == "web" }?.position == person)
    #expect(saved.notes.isEmpty)
  }

  @Test
  func `an empty list removes nothing, and says so`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(
      toolName: "remove_items",
      arguments: ["diagram": "shop", "ids": []],
    )

    #expect(try text(of: result) == "Removed nothing: ids was empty.")
  }

  /// The shop, with a second note about its arrow.
  private func shopWithNoteOnArrow() throws -> Diagram {
    try shopDiagram().applying([
      .addNote(DiagramNote(
        id: identifier("note-2"),
        text: "Retried",
        pinnedTo: identifier("web--api"),
        position: nil,
      )),
    ])
  }
}
