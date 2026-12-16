import MCP

extension AgentToolCatalogue {
  static let setDiagram = Tool(
    name: AgentToolName.setDiagram.rawValue,
    title: "Replace a diagram",
    description: """
    Replaces the whole diagram in one call, for a first draft or a deliberate rewrite. \
    Destructive: every box, arrow and note not in the call is removed. A box whose id is \
    already in the diagram keeps where the person put it and its size; new items are placed \
    by the app. Ids left out are made within the call, from names (Orders DB gives orders-db) \
    and from ends (web--api), so arrows and notes can name them; a parent may be any group in \
    the call; an arrow's ends and a note's about must be in the call. Mermaid blocks are kept \
    as they are (change them with set_mermaid), and no new item may take a block's id. All \
    of it, or nothing when one part is refused. Never send positions or sizes. It answers \
    with every id, and what it removed. For small changes use the other tools: they keep \
    everything else.
    """,
    inputSchema: schema(
      properties: [
        "diagram": diagramName,
        "title": string("The diagram's title."),
        "direction": words(["down", "right"], "Which way the diagram flows: down or right."),
        "nodes": array(of: node, "Every box, group and plain shape, in order."),
        "edges": array(of: edge, "Every arrow, in order."),
        "notes": array(of: note, "Every note, in order; their ids are note-1, note-2 and on."),
      ],
      required: ["diagram", "title", "direction", "nodes", "edges", "notes"],
    ),
    annotations: annotations("Replace a diagram", isDestructive: true, isIdempotent: true),
  )

  static let addNodes = Tool(
    name: AgentToolName.addNodes.rawValue,
    title: "Add boxes",
    description: """
    Adds boxes, groups or plain shapes to an open diagram as one batch: all of them, or none \
    when one is refused. Never send positions or sizes: the app places each new item beside \
    what is drawn, and nothing already drawn moves. A parent is a group already in the \
    diagram or one earlier in this call. It adds no arrows and changes no item already there. \
    It answers with the id of each item it made, in the order given.
    """,
    inputSchema: schema(
      properties: [
        "diagram": diagramName,
        "nodes": array(of: node, "The items to add, in order."),
      ],
      required: ["diagram", "nodes"],
    ),
    annotations: annotations("Add boxes", isIdempotent: false),
  )

  static let updateNode = Tool(
    name: AgentToolName.updateNode.rawValue,
    title: "Change a box",
    description: """
    Changes one box, group or plain shape: only the fields given change. Its id never changes, \
    even on a rename, and where it is and its size stay as they are. parent null or "" takes \
    it out of its group; status existing takes its badge away. A box takes no color and a \
    plain shape no tech. It answers with the id it changed.
    """,
    inputSchema: schema(
      properties: nodeFields.merging([
        "diagram": diagramName,
        "id": string("The id of the item to change."),
        "parent": nullableString(
          "The id of the group to move the item into; null or \"\" takes it out of its group.",
        ),
      ]) { _, given in given },
      required: ["diagram", "id"],
    ),
    annotations: annotations("Change a box", isIdempotent: true),
  )
}
