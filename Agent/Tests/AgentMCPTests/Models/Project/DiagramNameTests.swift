import Testing
@testable import AgentMCP

struct DiagramNameTests {
  @Test(arguments: [
    "checkout-flow",
    "a",
    "orders2",
    "2026-plan",
    String(repeating: "a", count: 48),
  ])
  func `a plain slug is a name`(text: String) throws {
    #expect(try DiagramName(validating: text).rawValue == text)
  }

  @Test(arguments: [
    "", "..", "../secrets", "a/b", "/tmp/x", "plan.diagram", "a.b", "Checkout", "two words",
    "-leading", "naïve", String(repeating: "a", count: 49),
  ])
  func `anything that is not a plain slug is refused`(text: String) {
    #expect(throws: AgentToolError.self) {
      try DiagramName(validating: text)
    }
  }
}
