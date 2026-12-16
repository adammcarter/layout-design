/// The words a popover row gives for what an agent is doing, such as "Changing Storefront" or
/// "Adding Refunds and 3 more". A note is untrusted, so neither its tool nor its item ids are
/// ever shown: the tool picks a phrase only when it is one the agent's tool serves, else
/// "Working", and an id shows only as the title the window's own diagram holds for it.
enum ActivityWording {
  /// The most characters a title shows before it is cut with an ellipsis.
  static let maximumTitleLength = 30

  /// The words for a tool run on the items, naming each item by its title.
  static func words(
    tool: String,
    items: [String],
    titles: (String) -> String?,
  ) -> String {
    switch tool {
    case "add_nodes":
      named("Adding", items, titles, otherwise: "Adding boxes")
    case "update_node":
      named("Changing", items, titles, otherwise: "Changing a box")
    case "remove_items":
      named("Removing", items, titles, otherwise: "Removing items")
    default:
      fixedPhrases[tool] ?? "Working"
    }
  }

  /// The phrases of the tools whose items are never named.
  private static let fixedPhrases = [
    "add_edges": "Connecting boxes",
    "update_edge": "Changing an arrow",
    "add_note": "Adding a note",
    "set_diagram": "Redrawing the diagram",
    "get_diagram": "Reading the diagram",
    "get_picture": "Looking at the diagram",
    "get_changes": "Reading your changes",
    "set_mermaid": "Adding a chart",
    "open_diagram": "Opening the diagram",
    "close_diagram": "Closing the diagram",
    "list_diagrams": "Listing diagrams",
  ]

  private static func named(
    _ verb: String,
    _ items: [String],
    _ titles: (String) -> String?,
    otherwise: String,
  ) -> String {
    var seen = Set<String>()
    let names = items.compactMap { identifier in
      titles(identifier).flatMap(shown)
    }.filter { name in
      seen.insert(name).inserted
    }

    switch names.count {
    case 0:
      return otherwise
    case 1:
      return "\(verb) \(names[0])"
    case 2:
      return "\(verb) \(names[0]) and \(names[1])"
    default:
      return "\(verb) \(names[0]) and \(names.count - 1) more"
    }
  }

  /// The title on one line, cut to the most characters; nil when blank.
  private static func shown(_ title: String) -> String? {
    let line = title.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    guard !line.isEmpty else {
      return nil
    }
    guard line.count > maximumTitleLength else {
      return line
    }

    var cut = line.prefix(maximumTitleLength - 1)
    while cut.last?.isWhitespace == true {
      cut.removeLast()
    }
    return cut + "…"
  }
}
