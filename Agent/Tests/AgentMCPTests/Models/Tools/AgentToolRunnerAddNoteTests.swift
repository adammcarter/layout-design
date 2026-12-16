import CoreDiagram
import Foundation
import MCP
import Testing
@testable import AgentMCP

struct AgentToolRunnerAddNoteTests {
  @Test
  func `a note about a Mermaid block is refused: no note attaches to one`() async throws {
    let project = try project(holding: shopWithBlock(), as: "shop")
    let before = try savedBytes("shop", in: project.url)
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(toolName: "add_note", arguments: [
      "diagram": "shop", "text": "Too many calls?", "about": "checkout-calls",
    ])

    #expect(result.isError == true)
    #expect(try text(of: result).contains("checkout-calls is a Mermaid block"))
    #expect(try text(of: result).contains("no arrow or note attaches to it"))
    #expect(try savedBytes("shop", in: project.url) == before)
  }

  @Test
  func `a note about a box gets the next free id, and is saved where it lands`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)

    let result = try await runner.run(
      toolName: "add_note",
      arguments: ["diagram": "shop", "text": "Why two calls?", "about": "api"],
    )

    let note = try #require(savedDiagram("shop", in: project.url).notes.last)
    #expect(result.isError != true)
    #expect(try text(of: result) == "Added note-2 to shop, about api.")
    #expect(try note.pinnedTo == identifier("api"))
    #expect(note.position != nil)
    #expect(note.position?.isPlacedByPerson == false)
  }

  @Test
  func `a free note and a note about an arrow read back in the same words`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)

    let free = try await runner.run(
      toolName: "add_note",
      arguments: ["diagram": "shop", "text": "Draft"],
    )
    _ = try await runner.run(
      toolName: "add_note",
      arguments: ["diagram": "shop", "text": "Retried", "about": "web--api"],
    )

    #expect(try text(of: free) == "Added note-2 to shop.")
    let notes = try await readout("shop", with: runner)["notes"]
    #expect(notes == [
      ["id": "note-1", "text": "Busy", "about": "api"],
      ["id": "note-2", "text": "Draft"],
      ["id": "note-3", "text": "Retried", "about": "web--api"],
    ])
  }

  @Test(arguments: [
    (["text": "Hm", "about": "ghost"], "ghost is not in the diagram"),
    (["text": "Hm", "about": "note-1"], "a note is about a box or arrow"),
    (["text": ""], "needs some words"),
    (["text": "  "], "needs some words"),
  ] as [([String: Value], String)])
  func `a refused note changes nothing, and names the fix`(
    note: [String: Value],
    fix: String,
  ) async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url)
    let before = try savedBytes("shop", in: project.url)
    var arguments = note
    arguments["diagram"] = "shop"

    let result = try await runner.run(toolName: "add_note", arguments: arguments)

    #expect(result.isError == true)
    #expect(try text(of: result).contains(fix))
    #expect(try savedBytes("shop", in: project.url) == before)
  }
}
