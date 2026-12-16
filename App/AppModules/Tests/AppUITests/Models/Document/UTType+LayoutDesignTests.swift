import Testing
import UniformTypeIdentifiers
@testable import AppUI

struct UTTypeLayoutDesignTests {
  @Test
  func `the diagram type has the app's identifier`() {
    // Whether the type conforms to JSON depends on the app's declaration of it, which a
    // test bundle does not carry; that is checked against the built app.
    #expect(UTType.layoutDesignDiagram.identifier == "com.adammcarter.layout-design.diagram")
  }
}
