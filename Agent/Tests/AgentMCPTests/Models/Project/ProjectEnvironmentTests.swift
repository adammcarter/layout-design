import Foundation
import Testing
@testable import AgentMCP

struct ProjectEnvironmentTests {
  private let workingDirectory = URL(fileURLWithPath: "/work/here", isDirectory: true)

  @Test
  func `the project is CLAUDE_PROJECT_DIR when it is set`() {
    let environment = ProjectEnvironment(
      variables: ["CLAUDE_PROJECT_DIR": "/projects/shop"],
      workingDirectory: workingDirectory,
    )

    #expect(environment.projectFolder.path == "/projects/shop")
  }

  @Test(arguments: [[:], ["CLAUDE_PROJECT_DIR": ""], ["HOME": "/Users/someone"]])
  func `the project is the working directory otherwise`(variables: [String: String]) {
    let environment = ProjectEnvironment(
      variables: variables,
      workingDirectory: workingDirectory,
    )

    #expect(environment.projectFolder.path == "/work/here")
  }

  @Test
  func `a diagram lives in the project's diagrams folder, named for its name`() throws {
    let environment = ProjectEnvironment(
      variables: ["CLAUDE_PROJECT_DIR": "/projects/shop"],
      workingDirectory: workingDirectory,
    )

    let file = try environment.fileURL(for: DiagramName(validating: "checkout-flow"))

    #expect(file.path == "/projects/shop/diagrams/checkout-flow.diagram")
  }
}
