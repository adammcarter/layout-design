import MCP

extension AgentToolCatalogue {
  static func tool(for name: MermaidToolName) -> Tool {
    switch name {
    case .setMermaid:
      setMermaid
    }
  }

  static let setMermaid = Tool(
    name: MermaidToolName.setMermaid.rawValue,
    title: "Add or replace a Mermaid block",
    description: """
    Adds a Mermaid block to the diagram, or replaces one: Mermaid text the app draws whole, as \
    one card. Use it for what boxes and arrows cannot say: a sequence of calls, a state \
    machine, a data model; never architecture, which is boxes and arrows. The card \
    stands beside the boxes; no arrow or note attaches to it. The text is drawn first: when \
    Mermaid cannot draw it, the call is refused with Mermaid's own message and nothing is \
    written; fix the text and send it again. Without id it adds a new block, placed by the \
    app, whose id comes from the title (else mermaid-1, mermaid-2). With the id of a block, \
    it replaces that block's text, keeping where it is and, when title is left out, its \
    title. It answers with the id and the size the picture was drawn at. Look at the result \
    with get_picture.
    """,
    inputSchema: schema(
      properties: [
        "diagram": diagramName,
        "source": string(
          """
          The Mermaid text, 1 to 20000 characters, such as sequenceDiagram, stateDiagram-v2 \
          or erDiagram followed by its lines.
          """,
        ),
        "id": string(
          """
          The id of the Mermaid block to replace, as get_diagram lists it under mermaid. \
          Left out, a new block is added.
          """,
        ),
        "title": string(
          """
          The words above the card, at most 120 characters. Left out on a replace, the old \
          title stays; "" clears it.
          """,
        ),
      ],
      required: ["diagram", "source"],
    ),
    annotations: annotations("Add or replace a Mermaid block", isIdempotent: false),
  )
}
