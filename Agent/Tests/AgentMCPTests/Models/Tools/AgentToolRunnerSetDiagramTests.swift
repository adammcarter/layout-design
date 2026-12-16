import CoreDiagram
import CoreGeometry
import Foundation
import MCP
import Testing
@testable import AgentMCP

struct AgentToolRunnerSetDiagramTests {
  @Test(arguments: [
    (
      [["from": "api", "to": "checkout-calls", "kind": "sync", "label": "calls"]] as Value,
      [] as Value,
    ),
    ([] as Value, [["text": "Busy?", "about": "checkout-calls"]] as Value),
  ] as [(Value, Value)])
  func `an arrow or a note aimed at a Mermaid block is refused, naming the block`(
    edges: Value,
    notes: Value,
  ) async throws {
    let project = try project(holding: shopWithBlock(), as: "shop")
    let before = try savedBytes("shop", in: project.url)
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "set_diagram", arguments: [
      "diagram": "shop", "title": "Shop", "direction": "down",
      "nodes": [["kind": "service", "name": "API"]], "edges": edges, "notes": notes,
    ])

    #expect(result.isError == true)
    #expect(try text(of: result).contains("checkout-calls is a Mermaid block"))
    #expect(try savedBytes("shop", in: project.url) == before)
  }

  @Test
  func `the Mermaid blocks are kept as they were, and named in the answer`() async throws {
    let project = try project(holding: shopWithBlock(), as: "shop")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "set_diagram", arguments: [
      "diagram": "shop", "title": "Shop", "direction": "down",
      "nodes": [["kind": "service", "name": "API"]], "edges": [], "notes": [],
    ])

    #expect(result.isError != true)
    #expect(try text(of: result).hasSuffix("; Mermaid blocks kept checkout-calls."))
    #expect(try savedDiagram("shop", in: project.url).figures.map(unplaced) == shopWithBlock()
      .figures)
  }

  @Test(arguments: [
    ["kind": "service", "name": "Checkout calls"] as Value,
    ["kind": "service", "name": "Calls", "id": "checkout-calls"],
  ])
  func `a new box whose id is a Mermaid block's is refused with a sentence`(
    node: Value,
  ) async throws {
    let project = try project(holding: shopWithBlock(), as: "shop")
    let before = try savedBytes("shop", in: project.url)
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "set_diagram", arguments: [
      "diagram": "shop", "title": "Shop", "direction": "down",
      "nodes": [node], "edges": [], "notes": [],
    ])

    #expect(result.isError == true)
    #expect(try text(of: result).contains("checkout-calls is the id of a Mermaid block"))
    #expect(try savedBytes("shop", in: project.url) == before)
  }

  private let draft: [String: Value] = [
    "diagram": "plan",
    "title": "Plan",
    "direction": "right",
    "nodes": [
      ["kind": "service", "name": "API", "tech": "Swift", "parent": "backend", "status": "new"],
      ["kind": "group", "name": "Backend"],
      ["kind": "datastore", "name": "Orders DB", "description": "Every order"],
      ["kind": "diamond", "name": "Paid?", "color": "orange", "status": "existing"],
    ],
    "edges": [
      ["from": "api", "to": "orders-db", "kind": "data", "label": "rows", "tech": "SQL"],
      ["from": "paid", "to": "api", "kind": "plain", "arrows": "both"],
    ],
    "notes": [
      ["text": "Hot path", "about": "api--orders-db"],
      ["text": "Draft"],
    ],
  ]

  @Test
  func `draws a first draft in one call, in the call's order and words`() async throws {
    let project = try project(holding: Diagram(title: "plan", direction: .down), as: "plan")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "set_diagram", arguments: draft)

    #expect(result.isError != true)
    #expect(try text(of: result) == """
    Set plan: nodes api, backend, orders-db, paid; edges api--orders-db, paid--api; notes \
    note-1, note-2.
    """)
    #expect(try await readout("plan", with: runner) == [
      "title": "Plan",
      "direction": "right",
      "nodes": [
        [
          "id": "api", "kind": "service", "name": "API", "tech": "Swift", "parent": "backend",
          "status": "new",
        ],
        ["id": "backend", "kind": "group", "name": "Backend"],
        ["id": "orders-db", "kind": "datastore", "name": "Orders DB", "description": "Every order"],
        ["id": "paid", "kind": "diamond", "name": "Paid?", "color": "orange"],
      ],
      "edges": [
        [
          "id": "api--orders-db", "from": "api", "to": "orders-db", "kind": "data",
          "label": "rows", "tech": "SQL",
        ],
        ["id": "paid--api", "from": "paid", "to": "api", "kind": "plain", "arrows": "both"],
      ],
      "notes": [
        ["id": "note-1", "text": "Hot path", "about": "api--orders-db"],
        ["id": "note-2", "text": "Draft"],
      ],
    ])
  }

  @Test
  func `everything not in the call is removed, and every new item is saved where it lands`(
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)

    _ = try await runner.run(toolName: "set_diagram", arguments: [
      "diagram": "shop", "title": "Shop", "direction": "down",
      "nodes": [["kind": "client", "name": "Web"], ["kind": "queue", "name": "Jobs"]],
      "edges": [], "notes": [["text": "Later"]],
    ])

    let saved = try savedDiagram("shop", in: project.url)
    #expect(saved.shapes.map(\.id.rawValue) == ["web", "jobs"])
    #expect(saved.connectors.isEmpty)
    #expect(saved.notes.map(\.text) == ["Later"])
    #expect(saved.shapes.allSatisfy { $0.position != nil })
    #expect(saved.notes.allSatisfy { $0.position != nil })
  }

  @Test
  func `a box already in the file keeps its saved place and size through a rewrite`(
  ) async throws {
    let person = DiagramPosition(point: Point(x: 640, y: 80), isPlacedByPerson: true)
    let size = Size(width: 240, height: 100)
    let start = try shopDiagram().applying([
      .move(identifier("api"), to: person),
      .resize(identifier("api"), to: size),
    ])
    let project = try project(holding: start, as: "shop")
    let runner = makeRunner(project: project.url)

    _ = try await runner.run(toolName: "set_diagram", arguments: [
      "diagram": "shop", "title": "Shop", "direction": "down",
      "nodes": [
        ["kind": "service", "name": "API", "tech": "Go"],
        ["kind": "datastore", "name": "DB"],
      ],
      "edges": [["from": "api", "to": "db", "kind": "data", "label": "rows"]],
      "notes": [],
    ])

    let saved = try savedDiagram("shop", in: project.url)
    let api = try #require(saved.shapes.first)
    #expect(api.id.rawValue == "api")
    #expect(api.subtitle == "Go")
    #expect(api.container == nil)
    #expect(api.position == person)
    #expect(api.size == size)
    #expect(saved.shapes.last?.position?.isPlacedByPerson == false)
  }

  @Test
  func `a note sent again with its words and pin keeps the place the person gave it`(
  ) async throws {
    let person = DiagramPosition(point: Point(x: 900, y: 300), isPlacedByPerson: true)
    let start = try shopDiagram().applying([.move(identifier("note-1"), to: person)])
    let project = try project(holding: start, as: "shop")
    let runner = makeRunner(project: project.url)

    _ = try await runner.run(toolName: "set_diagram", arguments: [
      "diagram": "shop", "title": "Shop", "direction": "down",
      "nodes": [["kind": "service", "name": "API"]],
      "edges": [], "notes": [["text": "Busy", "about": "api"], ["text": "New"]],
    ])

    let notes = try savedDiagram("shop", in: project.url).notes
    #expect(notes.map(\.id.rawValue) == ["note-1", "note-2"])
    #expect(notes.first?.position == person)
    #expect(notes.last?.position?.isPlacedByPerson == false)
  }

  @Test
  func `the boxes stand in the call's order, not the file's`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)

    _ = try await runner.run(toolName: "set_diagram", arguments: [
      "diagram": "shop", "title": "Shop", "direction": "down",
      "nodes": [
        ["kind": "service", "name": "API", "parent": "shop"],
        ["kind": "group", "name": "Shop"],
        ["kind": "client", "name": "Web", "parent": "shop"],
      ],
      "edges": [], "notes": [],
    ])

    let saved = try savedDiagram("shop", in: project.url)
    #expect(saved.shapes.map(\.id.rawValue) == ["api", "shop", "web"])
  }

  @Test
  func `the same rewrite twice leaves the file as the first left it`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)
    var arguments = draft
    arguments["diagram"] = "shop"

    _ = try await runner.run(toolName: "set_diagram", arguments: arguments)
    let first = try savedBytes("shop", in: project.url)
    _ = try await runner.run(toolName: "set_diagram", arguments: arguments)

    #expect(try savedBytes("shop", in: project.url) == first)
  }

  @Test(arguments: [
    ("nodes", [["kind": "service", "name": "API"], ["kind": "queue", "name": "Q", "id": "api"]]),
    ("nodes", [["kind": "service", "name": "API", "parent": "nowhere"]]),
    (
      "nodes",
      [["kind": "service", "name": "API", "parent": "db"], ["kind": "datastore", "name": "DB"]]
    ),
    ("nodes", [["kind": "service", "name": "API", "color": "red"]]),
    ("edges", [["from": "web", "to": "api", "kind": "sync"]]),
    ("edges", [["from": "api", "to": "old", "kind": "plain"]]),
    ("notes", [["text": "Hm", "about": "nothing"]]),
  ] as [(String, Value)])
  func `a refused rewrite changes nothing`(
    field: String,
    value: Value,
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)
    let before = try savedBytes("shop", in: project.url)
    var arguments: [String: Value] = [
      "diagram": "shop", "title": "Shop", "direction": "down",
      "nodes": [["kind": "client", "name": "Web"], ["kind": "service", "name": "API"]],
      "edges": [], "notes": [],
    ]
    arguments[field] = value

    let result = try await runner.run(toolName: "set_diagram", arguments: arguments)

    #expect(result.isError == true)
    #expect(try text(of: result).hasPrefix("Refused, and nothing changed"))
    #expect(try savedBytes("shop", in: project.url) == before)
  }
}

/// The figure without its place, which a write from outside saves where the layout put it.
private func unplaced(_ figure: DiagramFigure) -> DiagramFigure {
  var unplaced = figure
  unplaced.position = nil
  return unplaced
}
