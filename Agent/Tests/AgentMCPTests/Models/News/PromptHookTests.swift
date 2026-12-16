import CoreDiagram
import DiagramFiles
import Foundation
import MermaidRender
import Synchronization
import Testing
@testable import AgentMCP

/// The prompt hook: tells the person's edits to every diagram this reader has seen, once.
struct PromptHookTests {
  @Test
  func `holds no Mermaid renderer, so it can never start a web view`() {
    let hook = PromptHook(seen: MockSeenDiagrams(), files: CoordinatedDiagramFile())

    let held = Mirror(reflecting: hook).children.map(\.value)

    #expect(!held.isEmpty)
    #expect(!held.contains { value in value is any MermaidRendering })
  }

  private let seen = MockSeenDiagrams()

  @Test
  func `tells each seen diagram the person changed, then marks it seen`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    try save(Diagram(title: "Plan", direction: .down), as: "plan", in: project.url)
    let runner = makeRunner(project: project.url, seen: seen)
    _ = try await runner.run(
      toolName: "open_diagram",
      arguments: ["diagram": "shop", "show": false],
    )
    _ = try await runner.run(
      toolName: "open_diagram",
      arguments: ["diagram": "plan", "show": false],
    )
    try personEdits("shop", in: project.url) { diagram in
      try diagram.applying([.remove(identifier("note-1"))])
    }
    let hook = PromptHook(seen: seen, files: CoordinatedDiagramFile())

    let first = Lines()
    hook.run(write: first.append)
    let second = Lines()
    hook.run(write: second.append)
    let changes = try await runner.run(toolName: "get_changes", arguments: ["diagram": "shop"])

    #expect(first.all == ["""
    The person changed shop since you last looked:
    - removed note-1 "Busy"
    Do not list these back to the person; act on one only if it changes your work.
    """])
    #expect(second.all.isEmpty)
    #expect(try text(of: changes) == """
    Nothing new from the person in shop since you last looked. Last told:
    - removed note-1 "Busy"
    """)
  }

  @Test
  func `says nothing when the person changed nothing`() async throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: seen)
    _ = try await runner.run(
      toolName: "open_diagram",
      arguments: ["diagram": "shop", "show": false],
    )
    let hook = PromptHook(seen: seen, files: CoordinatedDiagramFile())

    let lines = Lines()
    hook.run(write: lines.append)

    #expect(lines.all.isEmpty)
  }

  @Test
  func `a closed diagram the person changed is not told`() async throws {
    let state = try TemporaryFolder()
    let store = SeenDiagramFolder(reader: "pid-123", root: state.url)
    let project = try project(holding: shopDiagram(), as: "shop")
    let runner = makeRunner(project: project.url, seen: store)
    _ = try await runner.run(
      toolName: "open_diagram",
      arguments: ["diagram": "shop", "show": false],
    )
    _ = try await runner.run(toolName: "close_diagram", arguments: ["diagram": "shop"])
    try personEdits("shop", in: project.url) { diagram in
      try diagram.applying([.remove(identifier("note-1"))])
    }
    let hook = PromptHook(seen: store, files: CoordinatedDiagramFile())

    let lines = Lines()
    hook.run(write: lines.append)

    #expect(lines.all.isEmpty)
  }

  @Test
  func `a coordinated read that times out falls back to a plain read`() throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let file = diagramFile("shop", in: project.url)
    try seen.markSeen(shopDiagram().applying([.setTitle("Old")]), in: file, summary: nil)
    let hook = PromptHook(seen: seen, files: TimingOutReader())

    let lines = Lines()
    hook.run(write: lines.append)

    #expect(lines.all == ["""
    The person changed shop since you last looked:
    - retitled the diagram "Old" to "Shop"
    Do not list these back to the person; act on one only if it changes your work.
    """])
  }

  @Test
  func `a seen diagram whose file is gone is skipped, and the others are still told`() throws {
    let project = try project(holding: shopDiagram(), as: "shop")
    let gone = diagramFile("gone", in: project.url)
    try seen.markSeen(shopDiagram(), in: gone, summary: nil)
    try seen.markSeen(
      shopDiagram().applying([.setDirection(.right)]),
      in: diagramFile("shop", in: project.url),
      summary: nil,
    )
    let hook = PromptHook(seen: seen, files: CoordinatedDiagramFile())

    let lines = Lines()
    hook.run(write: lines.append)

    #expect(lines.all == ["""
    The person changed shop since you last looked:
    - direction from right to down
    Do not list these back to the person; act on one only if it changes your work.
    """])
    #expect(seen.seenDiagram(for: gone) != nil)
  }
}

/// A coordinated reader whose app never answers.
struct TimingOutReader: DiagramFileReading {
  func readDiagram(at _: URL) throws(DiagramFileAccessError) -> Diagram {
    throw .timedOut
  }
}

/// Collects the lines a hook or watcher writes.
final class Lines: Sendable {
  private let lines = Mutex<[String]>([])

  var all: [String] {
    lines.withLock { lines in
      lines
    }
  }

  @Sendable
  func append(_ line: String) {
    lines.withLock { lines in
      lines.append(line)
    }
  }
}
