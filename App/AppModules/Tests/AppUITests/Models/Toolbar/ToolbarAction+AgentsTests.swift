import AppKit
import CoreDiagram
import Testing
@testable import AppUI

/// The toolbar's agents button: after Undo and Redo, always there, saying who is connected to
/// the window's diagram.
@MainActor
struct ToolbarActionAgentsTests {
  @Test
  func `the agents button stands alone after Undo and Redo, with the sparkles symbol`() {
    #expect(ToolbarAction.presence == [.agents])
    #expect(ToolbarAction.agents.title == "Agents")
    #expect(ToolbarAction.agents.symbolName == "sparkles")
    #expect(NSImage(systemSymbolName: "sparkles", accessibilityDescription: nil) != nil)
    #expect(ToolbarAction.agents.menuItems.isEmpty)
  }

  @Test
  func `the agents button can always be chosen, with or without a diagram`() {
    let live = LiveDiagram(diagram: Diagram(title: "Empty", direction: .down))

    #expect(ToolbarAction.agents.isEnabled(in: nil))
    #expect(ToolbarAction.agents.isEnabled(in: live))
  }

  @Test
  func `the agents button's tooltip is the summary's words`() throws {
    var roster = AgentRoster()
    try roster.hear(PresenceSample.message(), at: .zero)

    #expect(ToolbarAction.agents.help(in: nil) == "No agents connected")
    #expect(
      ToolbarAction.agents.help(in: nil, agents: AgentsSummary(agents: roster.agents))
        == "Claude Code is connected",
    )
  }
}
