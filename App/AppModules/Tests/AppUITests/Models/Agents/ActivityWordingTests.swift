import Testing
@testable import AppUI

/// The words a popover row gives for what an agent is doing, from an untrusted note: the
/// tool's own name picks the phrase, and an item shows only as its title in the window's
/// diagram.
struct ActivityWordingTests {
  /// The titles of the window's diagram, by id.
  private static let titles = [
    "storefront": "Storefront",
    "refunds": "Refunds",
    "returns": "Returns",
    "bank": "Bank",
    "ledger": "Ledger",
    "tax": "Tax",
  ]

  private static func words(
    _ tool: String,
    _ items: [String] = [],
  ) -> String {
    ActivityWording.words(tool: tool, items: items) { identifier in
      titles[identifier]
    }
  }

  @Test(arguments: [
    ("add_nodes", "Adding boxes"),
    ("update_node", "Changing a box"),
    ("remove_items", "Removing items"),
    ("add_edges", "Connecting boxes"),
    ("update_edge", "Changing an arrow"),
    ("add_note", "Adding a note"),
    ("set_diagram", "Redrawing the diagram"),
    ("get_diagram", "Reading the diagram"),
    ("get_picture", "Looking at the diagram"),
    ("get_changes", "Reading your changes"),
    ("set_mermaid", "Adding a chart"),
    ("open_diagram", "Opening the diagram"),
    ("close_diagram", "Closing the diagram"),
    ("list_diagrams", "Listing diagrams"),
  ])
  func `every tool the agent's tool serves has its own phrase`(
    tool: String,
    phrase: String,
  ) {
    #expect(Self.words(tool) == phrase)
  }

  @Test(arguments: ["", "Add_Nodes", "format_disk", "add_nodes ", "Changing Storefront"])
  func `a tool the app does not know reads Working, never its name`(tool: String) {
    #expect(Self.words(tool, ["storefront"]) == "Working")
  }

  @Test(arguments: [
    ("update_node", ["storefront"], "Changing Storefront"),
    ("add_nodes", ["refunds", "returns"], "Adding Refunds and Returns"),
    ("add_nodes", ["refunds", "returns", "bank", "ledger"], "Adding Refunds and 3 more"),
    ("remove_items", ["bank"], "Removing Bank"),
  ])
  func `one, two or many names read as a phrase`(
    tool: String,
    items: [String],
    phrase: String,
  ) {
    #expect(Self.words(tool, items) == phrase)
  }

  @Test
  func `an id the diagram does not hold is left out and never shown`() {
    let words = Self.words("add_nodes", ["evil-id", "refunds", "<script>"])

    #expect(words == "Adding Refunds")
    #expect(!words.contains("evil"))
    #expect(!words.contains("script"))
  }

  @Test
  func `with no id the diagram holds the phrase has no names`() {
    #expect(Self.words("update_node", ["unknown"]) == "Changing a box")
    #expect(Self.words("add_nodes", ["a", "b"]) == "Adding boxes")
  }

  @Test
  func `a long title is cut to 30 characters with an ellipsis`() {
    let long = String(repeating: "Payments ", count: 6)

    let words = ActivityWording.words(tool: "update_node", items: ["p"]) { _ in
      long
    }

    #expect(words == "Changing Payments Payments Payments Pa…")
    #expect(words.count <= "Changing ".count + 30)
  }

  @Test(arguments: ["", "   ", "\n"])
  func `a blank title counts as unknown`(title: String) {
    let words = ActivityWording.words(tool: "update_node", items: ["p"]) { _ in
      title
    }

    #expect(words == "Changing a box")
  }

  @Test
  func `a title spread over lines reads on one`() {
    let words = ActivityWording.words(tool: "update_node", items: ["p"]) { _ in
      "Order\n  service"
    }

    #expect(words == "Changing Order service")
  }

  @Test
  func `the same title named twice is named once`() {
    let words = ActivityWording.words(tool: "add_nodes", items: ["a", "b"]) { _ in
      "Shop"
    }

    #expect(words == "Adding Shop")
  }

  @Test
  func `arrows and notes never take names from their items`() {
    #expect(Self.words("add_edges", ["storefront", "bank"]) == "Connecting boxes")
    #expect(Self.words("update_edge", ["storefront"]) == "Changing an arrow")
    #expect(Self.words("add_note", ["storefront"]) == "Adding a note")
  }
}
