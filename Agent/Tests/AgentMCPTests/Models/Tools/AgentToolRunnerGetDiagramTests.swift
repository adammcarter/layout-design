import CoreDiagram
import CoreGeometry
import Foundation
import MCP
import Testing
@testable import AgentMCP

struct AgentToolRunnerGetDiagramTests {
  @Test
  func `a figure in another notation is listed with its notation`() async throws {
    var sketch = try mermaidBlock("sketch")
    sketch.notation = try FigureNotation(validating: "plantuml")
    let project = try project(holding: shopDiagram().applying([.addFigure(sketch)]), as: "shop")
    let runner = makeRunner(project: project.url)

    let fields = try await readout("shop", with: runner)

    #expect(fields["mermaid"] == [
      ["id": "sketch", "notation": "plantuml", "source": .string(sequenceText)],
    ])
  }

  @Test
  func `a diagram's Mermaid blocks are listed under mermaid with id, title and source only`(
  ) async throws {
    let diagram = try shopWithBlock().applying([.addFigure(mermaidBlock("mermaid-1"))])
    let project = try project(holding: diagram, as: "shop")
    let runner = makeRunner(project: project.url)

    let fields = try await readout("shop", with: runner)

    #expect(fields["mermaid"] == [
      ["id": "checkout-calls", "title": "Checkout calls", "source": .string(sequenceText)],
      ["id": "mermaid-1", "source": .string(sequenceText)],
    ])
  }

  @Test
  func `a diagram that was never opened is refused, naming open_diagram`() async throws {
    let project = try TemporaryFolder()
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "get_diagram", arguments: ["diagram": "plan"])

    #expect(result.isError == true)
    #expect(try text(of: result).contains("open_diagram"))
  }

  @Test
  func `reads the saved diagram in the agent's words, with no positions`() async throws {
    let project = try TemporaryFolder()
    let placed = try shopDiagram().applying([
      .move(
        identifier("api"),
        to: DiagramPosition(point: Point(x: 321, y: 654), isPlacedByPerson: true),
      ),
    ])
    try save(placed, as: "shop", in: project.url)
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "get_diagram", arguments: ["diagram": "shop"])

    let readout = try value(ofJSON: text(of: result))
    #expect(result.isError != true)
    #expect(readout == DiagramReadout.value(of: placed))
    #expect(readout.objectValue?["nodes"]?.arrayValue?[2] == [
      "id": "api", "kind": "service", "name": "API", "tech": "Swift", "parent": "shop",
    ])
    #expect(try !text(of: result).contains("321"))
  }
}
