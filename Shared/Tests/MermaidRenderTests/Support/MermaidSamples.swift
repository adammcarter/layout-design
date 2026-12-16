enum MermaidSamples {
  static let flowchart = """
  flowchart LR
    Agent[Agent] --> Tool[canvas tool]
    Tool --> File[(.diagram file)]
    File -.-> App[Mac app]
  """

  /// Draws its boxes with drop shadows unless they are turned off.
  static let sequence = """
  sequenceDiagram
    participant Agent
    participant Tool as canvas tool
    participant File as .diagram file
    Agent->>Tool: set_mermaid(block)
    Tool->>File: write block
    File-->>Tool: ok
    Tool-->>Agent: drew it
    Note over Tool,File: no app running
  """

  static let state = """
  stateDiagram-v2
    [*] --> Closed
    Closed --> Open: open file
    Open --> Edited: person drags
    Edited --> Saved: save
    Saved --> Open
    Open --> [*]: close
  """

  static let classes = """
  classDiagram
    class Diagram {
      +String title
      +[Node] nodes
      +add(Node node)
    }
    class Node {
      +String id
      +String name
    }
    Diagram "1" *-- "many" Node : holds
  """

  static let entityRelationship = """
  erDiagram
    DIAGRAM ||--o{ NODE : holds
    DIAGRAM ||--o{ EDGE : holds
    NODE ||--o{ EDGE : "starts"
    NODE {
      string id PK
      string name
      float x
    }
    EDGE {
      string id PK
      string from FK
      string to FK
    }
  """

  static let unparsable = """
  sequenceDiagram
    Alice->>: hi
  """

  static let allKinds = [flowchart, sequence, state, classes, entityRelationship]

  /// Front matter whose YAML aliases nest `levels` deep, ten to a level, under a small
  /// flowchart. Mermaid expands them inside `mermaid.parse` before it returns, which keeps the
  /// page busy for seconds at 7 levels and far longer at 8.
  static func aliasBomb(levels: Int) -> String {
    var lines = ["---", "a0: &a0 [1, 1]"]
    for level in 1 ... levels {
      let named = Array(repeating: "*a\(level - 1)", count: 10).joined(separator: ", ")
      lines.append("a\(level): &a\(level) [\(named)]")
    }
    lines += ["config:", "  theme: *a\(levels)", "---", "flowchart LR", "  A --> B"]
    return lines.joined(separator: "\n")
  }

  /// A kanban board whose cards carry shape data with YAML aliases nested `levels` deep, ten to
  /// a level, in three fields each, and no front matter. With seven cards seven deep Mermaid
  /// spends about 19 seconds in `mermaid.parse`.
  static func kanbanAliasBomb(
    cards: Int,
    levels: Int,
  ) -> String {
    var lines = ["kanban", "  todo[Todo]"]
    for card in 1 ... cards {
      let anchor = "k\(card)"
      var fields = ["x0: &\(anchor)0 [1, 1]"]
      for level in 1 ... levels {
        let named = Array(repeating: "*\(anchor)\(level - 1)", count: 10)
          .joined(separator: ", ")
        fields.append("x\(level): &\(anchor)\(level) [\(named)]")
      }
      for key in ["icon", "assigned", "ticket"] {
        fields.append("\(key): *\(anchor)\(levels)")
      }
      let data = fields.joined(separator: ", ")
      lines.append("    t\(card)[Task]@{ " + data + " }")
    }
    return lines.joined(separator: "\n")
  }

  /// One CSS rule, built in pieces so no line reads as a closure.
  static func css(
    _ selector: String,
    _ declarations: String,
  ) -> String {
    selector + " { " + declarations + " } "
  }

  /// A flowchart padded with a comment to exactly `length` characters.
  static func flowchart(length: Int) -> String {
    let start = "flowchart LR\n  A --> B\n%% "
    return start + String(repeating: "x", count: max(0, length - start.utf16.count))
  }
}
