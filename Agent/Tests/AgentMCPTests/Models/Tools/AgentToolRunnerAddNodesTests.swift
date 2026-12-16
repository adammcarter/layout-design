import CoreDiagram
import CoreGeometry
import CorePresets
import Foundation
import MCP
import Testing
@testable import AgentMCP

struct AgentToolRunnerAddNodesTests {
  @Test
  func `adds boxes with ids made from their names, and answers the ids in order`() async throws {
    let project = try opened("plan")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "add_nodes", arguments: [
      "diagram": "plan",
      "nodes": [
        ["kind": "service", "name": "Orders API", "tech": "Swift", "description": "Takes orders"],
        ["kind": "datastore", "name": "Orders DB"],
      ],
    ])

    let saved = try savedDiagram("plan", in: project.url)
    #expect(result.isError != true)
    #expect(try text(of: result).hasSuffix("orders-api, orders-db."))
    #expect(saved.shapes.map(\.id.rawValue) == ["orders-api", "orders-db"])
    #expect(saved.shapes.first?.subtitle == "Swift")
    #expect(saved.shapes.first?.detail == "Takes orders")
  }

  @Test
  func `two nodes with one name get two ids, and a given id is kept`() async throws {
    let project = try opened("plan")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "add_nodes", arguments: [
      "diagram": "plan",
      "nodes": [
        ["kind": "service", "name": "API"],
        ["kind": "service", "name": "API"],
        ["kind": "queue", "name": "Jobs", "id": "work"],
      ],
    ])

    #expect(try text(of: result).hasSuffix("api, api-2, work."))
  }

  @Test
  func `a group added earlier in the same call can be the parent`() async throws {
    let project = try opened("plan")
    let runner = makeRunner(project: project.url)

    _ = try await runner.run(toolName: "add_nodes", arguments: [
      "diagram": "plan",
      "nodes": [
        ["kind": "group", "name": "Backend"],
        ["kind": "service", "name": "API", "parent": "backend"],
      ],
    ])

    let saved = try savedDiagram("plan", in: project.url)
    #expect(saved.shapes.last?.container?.rawValue == "backend")
  }

  @Test(arguments: [
    (["kind": "service", "name": "API", "parent": "db"], "not a group"),
    (["kind": "service", "name": "API", "parent": "later"], "add the group earlier"),
    (["kind": "rectangle", "name": "Step", "tech": "Swift"], "Leave tech out"),
    (["kind": "service", "name": "API", "color": "red"], "Leave color out"),
    (["kind": "text", "name": ""], "no words"),
    (["kind": "service", "name": "API", "id": "db"], "already used"),
  ] as [([String: Value], String)])
  func `one refused node refuses the whole call, with a sentence naming the fix`(
    refused: [String: Value],
    fix: String,
  ) async throws {
    let project = try opened("plan")
    let runner = makeRunner(project: project.url)
    _ = try await runner.run(toolName: "add_nodes", arguments: [
      "diagram": "plan",
      "nodes": [["kind": "datastore", "name": "DB"]],
    ])
    let before = try Data(contentsOf: diagramFile("plan", in: project.url))

    let result = try await runner.run(toolName: "add_nodes", arguments: [
      "diagram": "plan",
      "nodes": [
        ["kind": "queue", "name": "Jobs"],
        .object(refused),
        ["kind": "group", "name": "Later"],
      ],
    ])

    #expect(result.isError == true)
    #expect(try text(of: result).contains(fix))
    #expect(try Data(contentsOf: diagramFile("plan", in: project.url)) == before)
  }

  @Test
  func `each new box is saved where it lands, and nothing already drawn moves`() async throws {
    let project = try TemporaryFolder()
    let person = DiagramPosition(point: Point(x: 900, y: 40), isPlacedByPerson: true)
    let start = try shopDiagram().applying([.move(identifier("web"), to: person)])
    try save(start, as: "shop", in: project.url)
    let runner = makeRunner(project: project.url)

    _ = try await runner.run(toolName: "add_nodes", arguments: [
      "diagram": "shop",
      "nodes": [["kind": "datastore", "name": "Orders DB"]],
    ])

    let saved = try savedDiagram("shop", in: project.url)
    let added = try #require(saved.shapes.last)
    let api = try #require(saved.shapes.first { $0.id.rawValue == "api" })
    #expect(added.id.rawValue == "orders-db")
    #expect(added.position != nil)
    #expect(added.position?.isPlacedByPerson == false)
    #expect(api.position != nil)
    #expect(saved.shapes.first { $0.id.rawValue == "web" }?.position == person)
  }

  @Test
  func `an empty list adds nothing, and says so`() async throws {
    let project = try opened("plan")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(
      toolName: "add_nodes",
      arguments: ["diagram": "plan", "nodes": []],
    )

    #expect(result.isError != true)
    #expect(try text(of: result) == "Added nothing: nodes was empty.")
    #expect(try savedDiagram("plan", in: project.url).shapes.isEmpty)
  }

  @Test
  func `a diagram that was never opened is refused, naming open_diagram`() async throws {
    let project = try TemporaryFolder()
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "add_nodes", arguments: [
      "diagram": "plan",
      "nodes": [["kind": "service", "name": "API"]],
    ])

    #expect(result.isError == true)
    #expect(try text(of: result).contains("Open it first with open_diagram"))
    #expect(!FileManager.default.fileExists(atPath: diagramFile("plan", in: project.url).path))
  }

  @Test
  func `what add_nodes saves reads back through get_diagram in the same words`() async throws {
    let project = try opened("plan")
    let runner = makeRunner(project: project.url)
    let nodes: [Value] = [
      ["kind": "group", "name": "Backend"],
      [
        "kind": "service", "name": "API", "tech": "Swift", "description": "Orders",
        "parent": "backend",
      ],
      ["kind": "ellipse", "name": "Start", "color": "green"],
    ]

    _ = try await runner.run(
      toolName: "add_nodes",
      arguments: ["diagram": "plan", "nodes": .array(nodes)],
    )
    let result = try await runner.run(toolName: "get_diagram", arguments: ["diagram": "plan"])

    let readout = try value(ofJSON: text(of: result))
    #expect(readout.objectValue?["nodes"] == [
      ["id": "backend", "kind": "group", "name": "Backend"],
      [
        "id": "api", "kind": "service", "name": "API", "tech": "Swift", "description": "Orders",
        "parent": "backend",
      ],
      ["id": "start", "kind": "ellipse", "name": "Start", "color": "green"],
    ])
  }

  @Test
  func `a node that still sends a status is refused as a field it does not take`() async throws {
    let project = try opened("plan")
    let runner = makeRunner(project: project.url)
    let before = try Data(contentsOf: diagramFile("plan", in: project.url))

    let error = try await #require(throws: MCPError.self) {
      try await runner.run(toolName: "add_nodes", arguments: [
        "diagram": "plan",
        "nodes": [["kind": "service", "name": "API", "status": "new"]],
      ])
    }

    #expect(error.code == -32602)
    #expect(error.localizedDescription.contains(
      "nodes[0] has \"status\", which it does not take",
    ))
    #expect(try Data(contentsOf: diagramFile("plan", in: project.url)) == before)
  }

  /// A project folder holding an empty diagram of the name, as open_diagram makes it.
  private func opened(_ name: String) throws -> TemporaryFolder {
    let project = try TemporaryFolder()
    try save(Diagram(title: name, direction: .down), as: name, in: project.url)
    return project
  }
}
