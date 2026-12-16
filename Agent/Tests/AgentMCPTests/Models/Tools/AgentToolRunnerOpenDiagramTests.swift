import CoreDiagram
import CoreGeometry
import CorePresets
import Foundation
import MCP
import Testing
@testable import AgentMCP

struct AgentToolRunnerOpenDiagramTests {
  @Test
  func `opening a diagram counts its Mermaid blocks when it has any`() async throws {
    let project = try project(holding: shopWithBlock(), as: "shop")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "open_diagram", arguments: [
      "diagram": "shop", "show": false,
    ])

    #expect(try text(of: result).contains(
      "It holds 2 boxes, 1 group, 1 arrow, 1 note and 1 Mermaid block.",
    ))
  }

  @Test
  func `a new diagram is made empty, titled with its name, flowing down`() async throws {
    let project = try TemporaryFolder()
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(
      toolName: "open_diagram",
      arguments: ["diagram": "checkout-flow", "show": false],
    )

    let saved = try savedDiagram("checkout-flow", in: project.url)
    #expect(result.isError != true)
    #expect(saved == Diagram(title: "checkout-flow", direction: .down))
    #expect(try text(of: result).contains("Made the diagram \"checkout-flow\""))
    #expect(try text(of: result).contains("0 boxes, 0 groups, 0 arrows and 0 notes"))
  }

  @Test
  func `a given title names a new diagram`() async throws {
    let project = try TemporaryFolder()
    let runner = makeRunner(project: project.url)

    _ = try await runner.run(
      toolName: "open_diagram",
      arguments: ["diagram": "checkout-flow", "title": "Checkout flow", "show": false],
    )

    #expect(try savedDiagram("checkout-flow", in: project.url).title == "Checkout flow")
  }

  @Test
  func `a diagram that exists opens as it is, and is not renamed`() async throws {
    let project = try TemporaryFolder()
    let shop = try shopDiagram()
    try save(shop, as: "shop", in: project.url)
    let before = try Data(contentsOf: diagramFile("shop", in: project.url))
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(
      toolName: "open_diagram",
      arguments: ["diagram": "shop", "title": "Another title", "show": false],
    )

    #expect(try Data(contentsOf: diagramFile("shop", in: project.url)) == before)
    #expect(try text(of: result).contains("Opened the diagram \"Shop\""))
    #expect(try text(of: result).contains("2 boxes, 1 group, 1 arrow and 1 note"))
  }

  @Test
  func `an empty, untitled diagram that exists is opened, not renamed`() async throws {
    let project = try TemporaryFolder()
    try save(Diagram(title: "", direction: .down), as: "blank", in: project.url)
    let before = try Data(contentsOf: diagramFile("blank", in: project.url))
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(
      toolName: "open_diagram",
      arguments: ["diagram": "blank", "title": "New title", "show": false],
    )

    #expect(try Data(contentsOf: diagramFile("blank", in: project.url)) == before)
    #expect(try text(of: result).hasPrefix("Opened the diagram"))
  }

  @Test(arguments: ["", "   "])
  func `a blank title gives a new diagram its name`(title: String) async throws {
    let project = try TemporaryFolder()
    let runner = makeRunner(project: project.url)

    _ = try await runner.run(
      toolName: "open_diagram",
      arguments: ["diagram": "plan", "title": .string(title), "show": false],
    )

    #expect(try savedDiagram("plan", in: project.url).title == "plan")
  }

  @Test
  func `reopening a diagram the person changed tells what they changed, once`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: MockSeenDiagrams())
    let open: [String: Value] = ["diagram": "shop", "show": false]

    let first = try await runner.run(toolName: "open_diagram", arguments: open)
    try personEdits("shop", in: project.url) { diagram in
      try diagram.applying([.setTitle("Shop v2")])
    }
    let reopened = try await runner.run(toolName: "open_diagram", arguments: open)
    let changes = try await runner.run(toolName: "get_changes", arguments: ["diagram": "shop"])

    #expect(try !text(of: first).contains("The person changed"))
    #expect(try text(of: reopened).hasSuffix("""

    The person changed shop since you last looked (now marked seen):
    - retitled the diagram "Shop" to "Shop v2"
    """))
    #expect(try text(of: changes) == """
    Nothing new from the person in shop since you last looked. Last told:
    - retitled the diagram "Shop" to "Shop v2"
    """)
  }

  @Test
  func `the person's changes are told even when another call runs while it is shown`(
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let shower = ReenteringShower()
    let runner = makeRunner(project: project.url, shower: shower, seen: MockSeenDiagrams())
    await shower.use(runner)
    _ = try await runner.run(
      toolName: "open_diagram",
      arguments: ["diagram": "shop", "show": false],
    )
    try personEdits("shop", in: project.url) { diagram in
      try diagram.applying([.setTitle("Shop v2")])
    }

    let reopened = try await runner.run(toolName: "open_diagram", arguments: ["diagram": "shop"])

    #expect(try text(of: reopened).contains("The Mac app has been asked to show it"))
    #expect(try text(of: reopened).hasSuffix("""

    The person changed shop since you last looked (now marked seen):
    - retitled the diagram "Shop" to "Shop v2"
    """))
  }

  @Test
  func `reopening a diagram the person saved unchanged tells nothing`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: MockSeenDiagrams())
    let open: [String: Value] = ["diagram": "shop", "show": false]
    _ = try await runner.run(toolName: "open_diagram", arguments: open)
    try personEdits("shop", in: project.url) { diagram in
      diagram
    }

    let reopened = try await runner.run(toolName: "open_diagram", arguments: open)

    #expect(try !text(of: reopened).contains("The person changed"))
  }

  @Test
  func `reopening after the person moved a box says so, never where`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: MockSeenDiagrams())
    let open: [String: Value] = ["diagram": "shop", "show": false]
    _ = try await runner.run(toolName: "open_diagram", arguments: open)
    try personEdits("shop", in: project.url) { diagram in
      try diagram.applying([
        .move(
          identifier("api"),
          to: DiagramPosition(point: Point(x: 321, y: 654), isPlacedByPerson: true),
        ),
      ])
    }

    let reopened = try await runner.run(toolName: "open_diagram", arguments: open)

    #expect(try text(of: reopened).hasSuffix("- moved api"))
    #expect(try !text(of: reopened).contains("321"))
  }

  @Test
  func `the file is shown unless the call says not to`() async throws {
    let project = try TemporaryFolder()
    let shower = MockDiagramShower()
    let runner = makeRunner(project: project.url, shower: shower)

    _ = try await runner.run(toolName: "open_diagram", arguments: ["diagram": "shown"])
    _ = try await runner.run(
      toolName: "open_diagram",
      arguments: ["diagram": "hidden", "show": false],
    )

    #expect(await shower.shown.map(\.lastPathComponent) == ["shown.diagram"])
  }

  @Test
  func `a failure to show is told in the answer, not as an error`() async throws {
    let project = try TemporaryFolder()
    let shower = MockDiagramShower(failure: .failed(status: 1))
    let runner = makeRunner(project: project.url, shower: shower)

    let result = try await runner.run(toolName: "open_diagram", arguments: ["diagram": "plan"])

    #expect(result.isError != true)
    #expect(try text(of: result).contains("It could not be shown"))
    #expect(FileManager.default.fileExists(atPath: diagramFile("plan", in: project.url).path))
  }

  @Test(arguments: ["../plan", "a/b", "plan.diagram", "Plan"])
  func `a name that is not a plain slug is refused with a sentence, and nothing is made`(
    name: String,
  ) async throws {
    let project = try TemporaryFolder()
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(
      toolName: "open_diagram",
      arguments: ["diagram": .string(name), "show": false],
    )

    #expect(result.isError == true)
    #expect(try text(of: result).contains("such as checkout-flow"))
    #expect(try FileManager.default.contentsOfDirectory(atPath: project.url.path).isEmpty)
  }

  @Test
  func `a file that is not a diagram is refused, and left alone`() async throws {
    let project = try TemporaryFolder()
    let file = diagramFile("notes", in: project.url)
    try FileManager.default.createDirectory(
      at: file.deletingLastPathComponent(),
      withIntermediateDirectories: true,
    )
    try Data("shopping list".utf8).write(to: file)
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(
      toolName: "open_diagram",
      arguments: ["diagram": "notes", "show": false],
    )

    #expect(result.isError == true)
    #expect(try text(of: result).contains("is not a diagram"))
    #expect(try Data(contentsOf: file) == Data("shopping list".utf8))
  }

  @Test
  func `a diagrams folder that cannot be made is told with a sentence`() async throws {
    let parent = try TemporaryFolder()
    try FileManager.default.setAttributes([.posixPermissions: 0o555], ofItemAtPath: parent.url.path)
    defer {
      try? FileManager.default.setAttributes(
        [.posixPermissions: 0o755],
        ofItemAtPath: parent.url.path,
      )
    }
    let runner = makeRunner(project: parent.url.appending(path: "project"))

    let result = try await runner.run(
      toolName: "open_diagram",
      arguments: ["diagram": "plan", "show": false],
    )

    #expect(result.isError == true)
    #expect(try text(of: result).contains("could not make the folder"))
  }
}

/// A diagram with two boxes, a group, an arrow and a note.
func shopDiagram() throws -> Diagram {
  let shop = try ShapePreset.group.makeShape(
    id: identifier("shop"),
    title: "Shop",
    subtitle: "",
    detail: "",
    container: nil,
  )
  let web = try ShapePreset.client.makeShape(
    id: identifier("web"),
    title: "Web",
    subtitle: "",
    detail: "",
    container: identifier("shop"),
  )
  let api = try ShapePreset.service.makeShape(
    id: identifier("api"),
    title: "API",
    subtitle: "Swift",
    detail: "",
    container: identifier("shop"),
  )
  let call = try ConnectorPreset.sync.makeConnector(
    id: identifier("web--api"),
    from: identifier("web"),
    to: identifier("api"),
    label: "orders",
    subtitle: "",
  )
  let note = try DiagramNote(
    id: identifier("note-1"),
    text: "Busy",
    pinnedTo: identifier("api"),
    position: nil,
  )
  return try Diagram(
    title: "Shop",
    direction: .down,
    shapes: [shop, web, api],
    connectors: [call],
    notes: [note],
  )
}
