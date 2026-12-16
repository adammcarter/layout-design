/// A note's JSON, written by hand, that passes one limit while every other field is fine.
enum PresenceBreach: CaseIterable {
  case longName
  case longIdentifier
  case tooManyDiagrams
  case pathForFingerprint
  case longTool
  case tooManyItems
  case longItem
  case activityWhileIdle
  case overSixteenKilobytes

  /// A note like the breaches, with no limit passed.
  static let plainNote = "{\"agent\":" + plainAgent
    + ",\"diagrams\":[],\"kind\":\"here\",\"sequence\":1}"

  /// Notes from the same helpers with no limit passed, one of each shape.
  static let plainNotes = [
    PresenceBreach.longName.note(),
    PresenceBreach.longName.note(kind: "working", activity: PresenceBreach.longName.activity()),
  ]

  /// The note as JSON text.
  var json: String {
    switch self {
    case .longName:
      note(agent: agent(name: repeated("n", 61)))
    case .longIdentifier:
      note(agent: agent(id: repeated("i", 65)))
    case .tooManyDiagrams:
      note(diagrams: Array(repeating: quoted(repeated("a", 64)), count: 21))
    case .pathForFingerprint:
      note(diagrams: [quoted("/Users/someone/diagrams/shop.diagram")])
    case .longTool:
      note(kind: "working", activity: activity(tool: repeated("t", 41)))
    case .tooManyItems:
      note(kind: "working", activity: activity(items: Array(repeating: "i", count: 51)))
    case .longItem:
      note(kind: "working", activity: activity(items: [repeated("i", 121)]))
    case .activityWhileIdle:
      note(kind: "idle", activity: activity())
    case .overSixteenKilobytes:
      note(padding: repeated(" ", 16 * 1024))
    }
  }

  private func note(
    agent: String = Self.plainAgent,
    kind: String = "here",
    diagrams: [String] = [],
    activity: String? = nil,
    padding: String = "",
  ) -> String {
    let fields = [
      "\"agent\":" + agent,
      "\"diagrams\":[" + diagrams.joined(separator: ",") + "]",
      "\"kind\":" + quoted(kind),
      "\"sequence\":1",
      "\"padding\":" + quoted(padding),
    ] + (activity.map { activity in
      ["\"activity\":" + activity]
    } ?? [])
    return Self.open + fields.joined(separator: ",") + Self.close
  }

  private static let open = "{"
  private static let close = "}"
  private static let plainAgent = "{\"id\":\"a\",\"name\":\"n\",\"processIdentifier\":1}"

  private func agent(
    id: String = "a",
    name: String = "n",
  ) -> String {
    Self.open + "\"id\":" + quoted(id) + ",\"name\":" + quoted(name)
      + ",\"processIdentifier\":1" + Self.close
  }

  private func activity(
    tool: String = "t",
    items: [String] = [],
  ) -> String {
    "{\"diagram\":" + quoted(repeated("a", 64))
      + ",\"items\":[" + items.map(quoted).joined(separator: ",") + "]"
      + ",\"tool\":" + quoted(tool) + "}"
  }

  private func quoted(_ text: String) -> String {
    "\"" + text + "\""
  }

  private func repeated(
    _ text: String,
    _ count: Int,
  ) -> String {
    String(repeating: text, count: count)
  }
}
