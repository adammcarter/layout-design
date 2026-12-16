import MCP

extension AgentToolCatalogue {
  static func tool(for name: NewsToolName) -> Tool {
    switch name {
    case .getChanges:
      getChanges
    case .closeDiagram:
      closeDiagram
    }
  }

  static let getChanges = Tool(
    name: NewsToolName.getChanges.rawValue,
    title: "What the person changed",
    description: """
    A short summary of what the PERSON changed in the diagram since you last looked at it \
    (opened it, read it, or were told by an earlier answer): added, removed, renamed, \
    restyled, re-pointed, moved and resized items, by id and name. It is the net change, not \
    a log, and never gives positions. Each edit is told once: a second call says nothing is \
    new and repeats the last summary for reference. Your own writes are never in it. Needs a \
    diagram you opened with open_diagram.
    """,
    inputSchema: schema(
      properties: ["diagram": diagramName],
      required: ["diagram"],
    ),
    annotations: annotations("What the person changed", isReadOnly: true, isIdempotent: false),
  )

  static let closeDiagram = Tool(
    name: NewsToolName.closeDiagram.rawValue,
    title: "Stop the news about a diagram",
    description: """
    Stops telling you what the person changes in the diagram: no notices between calls, no \
    summaries with their messages. It does NOT delete or close the file, and the person's \
    window stays open. open_diagram opens it again and tells what they changed meanwhile.
    """,
    inputSchema: schema(
      properties: ["diagram": diagramName],
      required: ["diagram"],
    ),
    annotations: annotations("Stop the news about a diagram", isIdempotent: true),
  )
}
