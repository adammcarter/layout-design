import Foundation
import MCP
import Testing
@testable import AgentMCP

/// What a call means to the notes, read from its arguments before it runs.
struct PresenceCallTests {
  private let project = ProjectEnvironment(
    variables: [ProjectEnvironment.projectVariable: "/nonexistent/project"],
    workingDirectory: URL(fileURLWithPath: "/nonexistent", isDirectory: true),
  )

  private let shopFile = URL(fileURLWithPath: "/nonexistent/project/diagrams/shop.diagram")

  @Test(arguments: [
    ("open_diagram", PresenceCall.Effect.opening(
      URL(fileURLWithPath: "/nonexistent/project/diagrams/shop.diagram"),
    )),
    ("close_diagram", .closing(URL(fileURLWithPath: "/nonexistent/project/diagrams/shop.diagram"))),
    ("get_picture", .working(URL(fileURLWithPath: "/nonexistent/project/diagrams/shop.diagram"))),
  ])
  func `a call naming a diagram opens, closes or works on its file`(
    tool: String,
    effect: PresenceCall.Effect,
  ) {
    #expect(PresenceCall(tool: tool, arguments: ["diagram": "shop"], project: project).effect
      == effect)
  }

  @Test(arguments: [
    [:],
    ["diagram": Value.string("../etc/passwd")],
    ["diagram": Value.int(3)],
  ] as [[String: Value]])
  func `a call naming no valid diagram tells nothing`(arguments: [String: Value]) {
    let call = PresenceCall(tool: "get_diagram", arguments: arguments, project: project)

    #expect(call.effect == .none)
    #expect(call.items.isEmpty)
  }

  @Test
  func `items are the ids a call names, and the ids its new boxes and arrows take`() {
    let call = PresenceCall(
      tool: "set_diagram",
      arguments: [
        "diagram": "shop",
        "nodes": [
          ["name": "Web App"],
          ["name": "API", "id": "api"],
        ],
        "edges": [["from": "web-app", "to": "api", "kind": "sync"]],
        "notes": [["text": "Why?", "about": "api"]],
      ],
      project: project,
    )

    #expect(call.items.count == 3)
    #expect(Set(call.items) == ["web-app", "api", "web-app--api"])
  }
}
