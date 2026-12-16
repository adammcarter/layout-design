import MCP

extension AgentToolCatalogue {
  static let openDiagram = Tool(
    name: AgentToolName.openDiagram.rawValue,
    title: "Open a diagram",
    description: """
    Makes or opens the diagram file diagrams/<diagram>.diagram in the project, and asks the \
    Mac to show it in its app without bringing it to the front. Call it before any other tool. \
    A new diagram starts empty, with the title given, flowing down. Opening a diagram that \
    exists never renames or changes it; opening one again tells what the person changed since \
    you last looked. It answers with the title and HOW MANY boxes, groups, arrows and notes \
    the diagram holds, not what they are: read those with get_diagram.
    """,
    inputSchema: schema(
      properties: [
        "diagram": diagramName,
        "title": string(
          """
          The title a NEW diagram starts with; the diagram's name when left out. Ignored when \
          the diagram already exists.
          """,
        ),
        "show": boolean(
          """
          Whether to ask the Mac to show the file in its app, behind the windows in front; \
          true when left out. A failure to show is reported in the answer, and the diagram is \
          still made or opened.
          """,
        ),
      ],
      required: ["diagram"],
    ),
    annotations: annotations("Open a diagram", isIdempotent: true),
  )

  static let listDiagrams = Tool(
    name: AgentToolName.listDiagrams.rawValue,
    title: "List the diagrams",
    description: """
    Lists the project's diagrams: the name of each file in diagrams/, sorted, with its title. \
    A file that cannot be read is listed with a note saying why. It gives no contents: read \
    one with get_diagram.
    """,
    inputSchema: schema(properties: [:], required: []),
    annotations: annotations("List the diagrams", isReadOnly: true, isIdempotent: true),
  )

  static let getDiagram = Tool(
    name: AgentToolName.getDiagram.rawValue,
    title: "Read a diagram",
    description: """
    Reads a diagram as it is saved now, the person's edits included, in words, as compact \
    JSON: its title and direction; every box, group and plain shape (id, kind, name, tech, \
    description, parent, status, color); every arrow (id, from, to, kind, label, tech, arrows, \
    status); every note (id, text, about); and, when there are any, every Mermaid block under \
    mermaid (id, title, source). A field with no value is left out, so a status left out is \
    existing and arrows left out is end. It NEVER gives positions or sizes: the app places \
    things, and where the person put them is theirs.
    """,
    inputSchema: schema(
      properties: ["diagram": diagramName],
      required: ["diagram"],
    ),
    annotations: annotations("Read a diagram", isReadOnly: true, isIdempotent: true),
  )
}
