import MCP

extension AgentToolCatalogue {
  static func tool(for name: PictureToolName) -> Tool {
    switch name {
    case .getPicture:
      getPicture
    }
  }

  static let getPicture = Tool(
    name: PictureToolName.getPicture.rawValue,
    title: "Picture a diagram",
    description: """
    A PNG of the diagram as saved now, drawn as the Mac app draws it, always in the light \
    appearance, never more than 2000 pixels on a side: the whole diagram, or only the boxes, \
    groups and Mermaid blocks named in focus, with whatever lies round them. Mermaid blocks \
    are drawn as the app draws them; a block Mermaid cannot draw shows Mermaid's message on \
    its card. A large diagram is drawn small \
    to fit, and one too large to read whole is refused: ask for part of it with focus. Use \
    it to SEE your work (crowding, crossings, \
    long labels); it is not a way to read the diagram: get_diagram gives its ids and words. \
    An empty diagram answers with a sentence. A picture over 4,000,000 bytes is refused: ask \
    for part of it with focus.
    """,
    inputSchema: schema(
      properties: [
        "diagram": diagramName,
        "focus": .object([
          "type": .string("array"),
          "description": .string(
            """
            The ids of the boxes, groups or Mermaid blocks to picture, 1 to 50; the picture \
            is the rectangle round them with a margin, so arrows and notes inside it show \
            too. Notes and arrows are not taken. Left out, the whole diagram.
            """,
          ),
          "items": .object(["type": .string("string")]),
          "minItems": .int(1),
          "maxItems": .int(50),
        ]),
      ],
      required: ["diagram"],
    ),
    annotations: annotations("Picture a diagram", isReadOnly: true, isIdempotent: true),
  )
}
