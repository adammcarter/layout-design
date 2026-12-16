import CoreDiagram
import DiagramFiles
import Foundation
import MCP
import Testing
@testable import AgentMCP

struct AgentToolRunnerListDiagramsTests {
  @Test
  func `lists each diagram by name, sorted, with its title`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    try save(
      Diagram(title: "Checkout flow", direction: .down),
      as: "checkout-flow",
      in: project.url,
    )
    try Data("not a diagram".utf8).write(to: project.url.appending(path: "diagrams/readme.txt"))
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "list_diagrams", arguments: [:])

    #expect(result.isError != true)
    #expect(try text(of: result) == """
    2 diagrams:
    checkout-flow: "Checkout flow"
    shop: "Shop"
    """)
  }

  @Test
  func `the list is sorted whatever order the folder gives`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    try save(Diagram(title: "Admin", direction: .down), as: "admin", in: project.url)
    try save(Diagram(title: "Shop admin", direction: .down), as: "shop-admin", in: project.url)
    let lister = MockFolderLister(names: ["shop-admin.diagram", "shop.diagram", "admin.diagram"])
    let runner = makeRunner(project: project.url, lister: lister)

    let result = try await runner.run(toolName: "list_diagrams", arguments: [:])

    #expect(try text(of: result) == """
    3 diagrams:
    admin: "Admin"
    shop: "Shop"
    shop-admin: "Shop admin"
    """)
  }

  @Test
  func `a file that cannot be read is listed with a note, not refused`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    try Data("shopping list".utf8).write(to: diagramFile("broken", in: project.url))
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "list_diagrams", arguments: nil)

    #expect(result.isError != true)
    #expect(try text(of: result) == """
    2 diagrams:
    broken: not readable. It is not a diagram file at all.
    shop: "Shop"
    """)
  }

  @Test
  func `a file whose name is not a diagram name is listed with a note`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    try DiagramFile.write(
      Diagram(title: "Old", direction: .down),
      to: project.url.appending(path: "diagrams/Old Plan.diagram"),
    )
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "list_diagrams", arguments: [:])

    #expect(try text(of: result).contains("""
    Old Plan.diagram: not a name the tools open; rename the file to a slug such as old-plan.
    """))
  }

  @Test
  func `a project with no diagrams folder has none`() async throws {
    let project = try TemporaryFolder()
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "list_diagrams", arguments: [:])

    #expect(result.isError != true)
    #expect(try text(of: result) == "No diagrams yet. Make one with open_diagram.")
    #expect(try FileManager.default.contentsOfDirectory(atPath: project.url.path).isEmpty)
  }

  @Test
  func `a diagrams folder that cannot be read is told with a sentence`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let folder = project.url.appending(path: "diagrams")
    try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: folder.path)
    defer {
      try? FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: folder.path)
    }
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "list_diagrams", arguments: [:])

    #expect(result.isError == true)
    #expect(try text(of: result).contains("could not list the folder"))
  }
}
