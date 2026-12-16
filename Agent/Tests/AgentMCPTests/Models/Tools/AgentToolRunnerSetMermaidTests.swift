import CoreDiagram
import CoreGeometry
import Foundation
import MCP
import MermaidRender
import Testing
@testable import AgentMCP

struct AgentToolRunnerSetMermaidTests {
  @Test
  func `a replace with the same text and title changes nothing and says so`() async throws {
    let project = try project(holding: shopWithBlock(), as: "shop")
    let runner = makeRunner(project: project.url)
    _ = try await runner.run(toolName: "set_mermaid", arguments: [
      "diagram": "shop", "id": "checkout-calls", "source": .string(sequenceText),
    ])
    let before = try savedBytes("shop", in: project.url)

    let result = try await runner.run(toolName: "set_mermaid", arguments: [
      "diagram": "shop", "id": "checkout-calls", "source": .string(sequenceText),
    ])

    #expect(result.isError != true)
    #expect(try text(of: result) == """
    checkout-calls already had that text and title; nothing changed.
    """)
    #expect(try savedBytes("shop", in: project.url) == before)
  }

  @Test(arguments: [(120, false), (121, true)])
  func `a title over 120 characters is refused, writing nothing`(
    length: Int,
    isRefused: Bool,
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let before = try savedBytes("shop", in: project.url)
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "set_mermaid", arguments: [
      "diagram": "shop",
      "source": .string(sequenceText),
      "title": .string(String(repeating: "T", count: length)),
    ])

    #expect((result.isError == true) == isRefused)
    if isRefused {
      #expect(try text(of: result).contains("longer than 120 characters"))
      #expect(try savedBytes("shop", in: project.url) == before)
    }
  }

  @Test
  func `a new titled block takes its id from the title and its size from the picture`(
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let renderer = MockMermaidRenderer(width: 320, height: 180)
    let runner = makeRunner(project: project.url, renderer: renderer)

    let result = try await runner.run(toolName: "set_mermaid", arguments: [
      "diagram": "shop", "source": .string(sequenceText), "title": "Checkout calls",
    ])

    let saved = try #require(savedDiagram("shop", in: project.url).figures.first)
    #expect(result.isError != true)
    #expect(try text(of: result) == """
    Added the Mermaid block checkout-calls to shop. Mermaid drew it, 320 by 180 points.
    """)
    #expect(saved.id.rawValue == "checkout-calls")
    #expect(saved.title == "Checkout calls")
    #expect(saved.notation.rawValue == "mermaid")
    #expect(saved.source == sequenceText)
    #expect(saved.size == Size(width: 320, height: 180))
    #expect(renderer.sources == [sequenceText])
    #expect(renderer.appearances == [.light])
  }

  @Test
  func `a new block is sent with no position, lands where the layout puts it, and is saved there`(
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)

    _ = try await runner.run(toolName: "set_mermaid", arguments: [
      "diagram": "shop", "source": .string(sequenceText),
    ])

    let saved = try #require(savedDiagram("shop", in: project.url).figures.first)
    let position = try #require(saved.position)
    #expect(!position.isPlacedByPerson)
    #expect(try savedDiagram("shop", in: project.url).shapes.map(\.id) == shopDiagram().shapes
      .map(\.id))
  }

  @Test
  func `an untitled block is mermaid-1, then mermaid-2`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)

    let first = try await runner.run(toolName: "set_mermaid", arguments: [
      "diagram": "shop", "source": "stateDiagram-v2\n  [*] --> Paid",
    ])
    let second = try await runner.run(toolName: "set_mermaid", arguments: [
      "diagram": "shop", "source": "erDiagram\n  ORDER ||--o{ LINE : holds", "title": "",
    ])

    #expect(try text(of: first).hasPrefix("Added the Mermaid block mermaid-1 to shop."))
    #expect(try text(of: second).hasPrefix("Added the Mermaid block mermaid-2 to shop."))
    #expect(try savedDiagram("shop", in: project.url).figures.map(\.id.rawValue) == [
      "mermaid-1", "mermaid-2",
    ])
  }

  @Test(arguments: [
    (5000.0, 100.0, 2000.0, 40.0),
    (640.0, 4000.0, 320.0, 2000.0),
  ])
  func `the saved size is the picture's, brought within the limits a diagram keeps`(
    width: Double,
    height: Double,
    savedWidth: Double,
    savedHeight: Double,
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(
      project: project.url,
      renderer: MockMermaidRenderer(width: width, height: height),
    )

    let result = try await runner.run(toolName: "set_mermaid", arguments: [
      "diagram": "shop", "source": .string(sequenceText),
    ])

    let saved = try #require(savedDiagram("shop", in: project.url).figures.first)
    #expect(result.isError != true)
    #expect(saved.size == Size(width: savedWidth, height: savedHeight))
  }

  @Test
  func `a replace keeps the block's place, its place in the list and its title`() async throws {
    let placed = DiagramPosition(point: Point(x: 900, y: 40), isPlacedByPerson: true)
    let diagram = try shopDiagram().applying([
      .addFigure(mermaidBlock("calls", title: "Calls", position: placed)),
      .addFigure(mermaidBlock("states", title: "States")),
    ])
    let project = try project(holding: diagram, as: "shop")
    let runner = makeRunner(
      project: project.url,
      renderer: MockMermaidRenderer(width: 420, height: 260),
    )

    let result = try await runner.run(toolName: "set_mermaid", arguments: [
      "diagram": "shop", "id": "calls", "source": "sequenceDiagram\n  A->>B: pay",
    ])

    let figures = try savedDiagram("shop", in: project.url).figures
    let calls = try #require(figures.first)
    #expect(try text(of: result) == """
    Replaced the Mermaid block calls in shop. Mermaid drew it, 420 by 260 points.
    """)
    #expect(figures.map(\.id.rawValue) == ["calls", "states"])
    #expect(calls.position == placed)
    #expect(calls.title == "Calls")
    #expect(calls.source == "sequenceDiagram\n  A->>B: pay")
    #expect(calls.size == Size(width: 420, height: 260))
  }

  @Test(arguments: [("", ""), ("Payment calls", "Payment calls")])
  func `a replace given a title takes it, and an empty title clears it`(
    title: String,
    saved: String,
  ) async throws {
    let diagram = try shopDiagram().applying([
      .addFigure(mermaidBlock("calls", title: "Calls")),
    ])
    let project = try project(holding: diagram, as: "shop")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "set_mermaid", arguments: [
      "diagram": "shop", "id": "calls", "source": .string(sequenceText), "title": .string(title),
    ])

    #expect(result.isError != true)
    #expect(try savedDiagram("shop", in: project.url).figures.first?.title == saved)
  }

  @Test(arguments: [
    ("ghost", "ghost is not in the diagram"),
    ("api", "api is a box, not a Mermaid block"),
    ("web--api", "web--api is an arrow, not a Mermaid block"),
    ("note-1", "note-1 is a note, not a Mermaid block"),
  ])
  func `a replace of an id that is not a Mermaid block is refused, writing nothing`(
    id: String,
    words: String,
  ) async throws {
    let project = try project(holding: shopWithBlock(), as: "shop")
    let before = try savedBytes("shop", in: project.url)
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "set_mermaid", arguments: [
      "diagram": "shop", "id": .string(id), "source": .string(sequenceText),
    ])

    #expect(result.isError == true)
    #expect(try text(of: result).contains(words))
    #expect(try savedBytes("shop", in: project.url) == before)
  }

  @Test
  func `a figure in another notation is not a Mermaid block, and is not replaced`(
  ) async throws {
    var sketch = try mermaidBlock("sketch")
    sketch.notation = try FigureNotation(validating: "plantuml")
    let project = try project(holding: shopDiagram().applying([.addFigure(sketch)]), as: "shop")
    let before = try savedBytes("shop", in: project.url)
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "set_mermaid", arguments: [
      "diagram": "shop", "id": "sketch", "source": .string(sequenceText),
    ])

    #expect(result.isError == true)
    #expect(try text(of: result).contains("sketch is written in plantuml, not Mermaid"))
    #expect(try savedBytes("shop", in: project.url) == before)
  }

  @Test
  func `text Mermaid cannot draw is refused with Mermaid's own message, writing nothing`(
  ) async throws {
    let broken = "sequenceDiagram\n  Web->>"
    let message = "Parse error on line 2: Expecting 'ACTOR', got 'NEWLINE'"
    let project = try project(holding: shopDiagram(), as: "shop")
    let before = try savedBytes("shop", in: project.url)
    let runner = makeRunner(
      project: project.url,
      renderer: MockMermaidRenderer(failures: [broken: .cannotDraw(message: message)]),
    )

    let result = try await runner.run(toolName: "set_mermaid", arguments: [
      "diagram": "shop", "source": .string(broken), "title": "Calls",
    ])

    #expect(result.isError == true)
    #expect(try text(of: result).contains(message))
    #expect(try text(of: result).hasPrefix("Refused, and nothing was written"))
    #expect(try savedBytes("shop", in: project.url) == before)
  }

  @Test(arguments: [
    ("", "empty"),
    (" \n\t", "empty"),
    (String(repeating: "a", count: 20001), "longer than 20000"),
    (String(repeating: "😀", count: 10001), "longer than 20000"),
  ])
  func `blank or over-long text is refused before Mermaid sees it, writing nothing`(
    source: String,
    words: String,
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let before = try savedBytes("shop", in: project.url)
    let renderer = MockMermaidRenderer()
    let runner = makeRunner(project: project.url, renderer: renderer)

    let result = try await runner.run(toolName: "set_mermaid", arguments: [
      "diagram": "shop", "source": .string(source),
    ])

    #expect(result.isError == true)
    #expect(try text(of: result).contains(words))
    #expect(renderer.sources.isEmpty)
    #expect(try savedBytes("shop", in: project.url) == before)
  }

  @Test
  func `text of exactly 20000 characters is drawn`() async throws {
    let source = "graph TD\n%%" + String(repeating: "a", count: 20000 - 11)
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "set_mermaid", arguments: [
      "diagram": "shop", "source": .string(source),
    ])

    #expect(source.utf16.count == 20000)
    #expect(result.isError != true)
  }

  @Test
  func `a missing Mermaid library is told as an install fault, writing nothing`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let before = try savedBytes("shop", in: project.url)
    let runner = makeRunner(
      project: project.url,
      renderer: MockMermaidRenderer(failures: [sequenceText: .libraryMissing]),
    )

    let result = try await runner.run(toolName: "set_mermaid", arguments: [
      "diagram": "shop", "source": .string(sequenceText),
    ])

    #expect(result.isError == true)
    #expect(try text(of: result).contains("Mermaid library is missing from its install"))
    #expect(try savedBytes("shop", in: project.url) == before)
  }

  @Test
  func `the answer tells the person's unseen changes, as every write does`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: MockSeenDiagrams())
    _ = try await runner.run(
      toolName: "open_diagram",
      arguments: ["diagram": "shop", "show": false],
    )
    try personEdits("shop", in: project.url) { diagram in
      try diagram.applying([.setTitle("Shop v2")])
    }

    let result = try await runner.run(toolName: "set_mermaid", arguments: [
      "diagram": "shop", "source": .string(sequenceText), "title": "Calls",
    ])

    #expect(try text(of: result) == """
    Added the Mermaid block calls to shop. Mermaid drew it, 300 by 200 points.
    The person changed shop since you last looked (now marked seen):
    - retitled the diagram "Shop" to "Shop v2"
    """)
  }
}
