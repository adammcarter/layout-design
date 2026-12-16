import CoreDiagram
import Testing
@testable import AppUI

/// An agent's note names items by id; the window shows only the titles its own diagram holds.
struct DiagramItemTitlesTests {
  @Test
  func `a box the diagram holds gives its title`() throws {
    let diagram = try ChangeDiagrams.shop()

    #expect(diagram.title(ofItemNamed: "web") == "Web Shop")
  }

  @Test(arguments: ["", "refunds", "web--bank", "Web Shop", "WEB", " web"])
  func `an id the diagram holds no box for gives nothing`(identifier: String) throws {
    let diagram = try ChangeDiagrams.shop()

    #expect(diagram.title(ofItemNamed: identifier) == nil)
  }
}
