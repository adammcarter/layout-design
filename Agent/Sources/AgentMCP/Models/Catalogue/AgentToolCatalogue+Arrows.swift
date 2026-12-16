import MCP

extension AgentToolCatalogue {
  static let addEdges = Tool(
    name: AgentToolName.addEdges.rawValue,
    title: "Add arrows",
    description: """
    Connects boxes already in the diagram with labelled arrows or plain connectors, as one \
    batch: all of them, or none when one is refused. Every kind but plain needs a label \
    saying what flows or why; only plain takes arrows. Each id is made from the ends \
    (web--api, then web--api-2). It answers with the ids it made, in order.
    """,
    inputSchema: schema(
      properties: [
        "diagram": diagramName,
        "edges": array(of: edge, "The arrows to add, in order."),
      ],
      required: ["diagram", "edges"],
    ),
    annotations: annotations("Add arrows", isIdempotent: false),
  )

  static let updateEdge = Tool(
    name: AgentToolName.updateEdge.rawValue,
    title: "Change an arrow",
    description: """
    Changes one arrow: only the fields given change, and its id never does, even when its \
    ends change. A new kind keeps the label, tech and status and takes that kind's \
    arrowheads. Every kind but plain needs a label; only plain takes arrows. status existing \
    takes its badge away. It answers with the id it changed.
    """,
    inputSchema: schema(
      properties: edgeFields.merging([
        "diagram": diagramName,
        "id": string("The id of the arrow to change."),
      ]) { _, given in given },
      required: ["diagram", "id"],
    ),
    annotations: annotations("Change an arrow", isIdempotent: true),
  )

  static let addNote = Tool(
    name: AgentToolName.addNote.rawValue,
    title: "Add a note",
    description: """
    Pins a note or question to a box or arrow, or adds a free note when about is left out. \
    The app places it beside what it is about. It answers with the note's id: note-1, note-2 \
    and on.
    """,
    inputSchema: schema(
      properties: [
        "diagram": diagramName,
        "text": string("The note's words: a remark or a question for the person."),
        "about": string(
          "The id of the box or arrow the note is about. Left out, the note is free.",
        ),
      ],
      required: ["diagram", "text"],
    ),
    annotations: annotations("Add a note", isIdempotent: false),
  )

  static let removeItems = Tool(
    name: AgentToolName.removeItems.rawValue,
    title: "Remove items",
    description: """
    Removes boxes, groups, arrows, notes and Mermaid blocks by id, as one batch. \
    Destructive. A removed box takes its arrows and the notes on them; a removed arrow takes \
    its notes; a removed group keeps what it held, which moves out of it; a Mermaid block \
    goes alone. An id not in the diagram refuses the whole call. It answers with each id \
    removed and what went with it.
    """,
    inputSchema: schema(
      properties: [
        "diagram": diagramName,
        "ids": .object([
          "type": .string("array"),
          "description": .string("The ids of the items to remove."),
          "items": .object(["type": .string("string")]),
        ]),
      ],
      required: ["diagram", "ids"],
    ),
    annotations: annotations("Remove items", isDestructive: true, isIdempotent: true),
  )
}
