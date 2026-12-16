import CoreDiagram
import Testing
@testable import AgentMCP

/// A rename is told once: alone it is one plain line, and among other changes the item is
/// named by its old name, so the new name is never repeated.
struct ChangeSummaryRenameTests {
  /// A rename alone is one plain line naming the item, its old name and its new one, once.
  @Test
  func `a change that is only a rename reads as one plain line`() throws {
    let seen = try shopDiagram().applying([.addFigure(mermaidBlock("calls", title: "Calls"))])
    var calls = try #require(seen.figures.first)
    calls.title = "Payment calls"
    var now = try changingShape("api", in: seen) { api in
      api.title = "Gateway"
    }
    now = try changingShape("web", in: now) { web in
      web.title = ""
    }
    now = try now.applying([.changeFigure(calls)])

    #expect(ChangeSummary.lines(from: seen, to: now) == [
      "renamed web \"Web\" to none",
      "renamed api \"API\" to \"Gateway\"",
      "retitled Mermaid block calls \"Calls\" to \"Payment calls\"",
    ])
  }

  /// A change of several parts names the item by its old name, so the new one is told once.
  @Test
  func `a rename among other changes tells the new name once`() throws {
    let seen = try shopDiagram()
    let now = try changingShape("api", in: seen) { api in
      api.title = "Mailer"
      api.subtitle = "Go"
    }

    let lines = ChangeSummary.lines(from: seen, to: now)

    #expect(lines == [
      "changed api \"API\": renamed to \"Mailer\", tech from \"Swift\" to \"Go\"",
    ])
    #expect(lines.first?.components(separatedBy: "Mailer").count == 2)
  }
}
