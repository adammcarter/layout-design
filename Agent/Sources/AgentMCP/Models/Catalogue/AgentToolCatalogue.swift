import CorePresets
import MCP

/// The tools as data: what `tools/list` serves, and the schema each call is checked against.
/// Built from `AgentToolName`, `MermaidToolName`, `NewsToolName` and `PictureToolName`, so a
/// tool cannot be advertised without a name the runner handles.
enum AgentToolCatalogue {
  static let tools: [Tool] = AgentToolName.allCases.map(tool(for:))
    + MermaidToolName.allCases.map(tool(for:))
    + NewsToolName.allCases.map(tool(for:))
    + PictureToolName.allCases.map(tool(for:))

  static func tool(for name: AgentToolName) -> Tool {
    switch name {
    case .openDiagram:
      openDiagram
    case .listDiagrams:
      listDiagrams
    case .getDiagram:
      getDiagram
    case .setDiagram:
      setDiagram
    case .addNodes:
      addNodes
    case .updateNode:
      updateNode
    case .addEdges:
      addEdges
    case .updateEdge:
      updateEdge
    case .addNote:
      addNote
    case .removeItems:
      removeItems
    }
  }

  // MARK: - Shared fields

  static let diagramName = string(
    """
    The diagram's short name, such as checkout-flow: lowercase letters, digits and hyphens. \
    It names the file diagrams/<name>.diagram in the project; it is not a path or a title.
    """,
  )

  static let status = words(
    StatusWord.words,
    """
    A proposed change: new, changed, or removed (drawn crossed out). existing, or leaving it \
    out, means none, and is never read back.
    """,
  )

  /// What a box, group or plain shape is, in words: every field but its id.
  static let nodeFields: [String: Value] = [
    "kind": words(
      ShapePreset.allCases.map(\.word),
      """
      What the item is. Boxes: person, client, service, datastore, queue, external, \
      component. A group holds other items. Plain shapes, which say nothing about what a \
      thing is: rectangle, rounded, ellipse, diamond, text.
      """,
    ),
    "name": string("The words shown on the item. A text shape needs some; others may be empty."),
    "tech": string(
      "The technology, shown under the name, such as Postgres. Not for a plain shape.",
    ),
    "description": string("A longer note about the item, kept with it."),
    "parent": string("The id of the group the item sits inside."),
    "status": status,
    "color": words(
      ColorName.allCases.map(\.word),
      "The colour of a plain shape. Boxes and groups take theirs from their kind.",
    ),
  ]

  /// What an arrow is, in words: every field but its id.
  static let edgeFields: [String: Value] = [
    "from": string("The id of the box the arrow starts at."),
    "to": string("The id of the box the arrow points to."),
    "kind": words(
      ConnectorPreset.allCases.map(\.word),
      """
      What the arrow means: sync (a call that waits), async (a message that does not), data \
      (data flowing or stored), depends (needs the other to work), or plain (a line that says \
      nothing, as between plain shapes).
      """,
    ),
    "label": string(
      "What flows or why, shown on the arrow. Every kind but plain needs one.",
    ),
    "tech": string("The technology, shown under the label, such as HTTPS or Kafka."),
    "status": status,
    "arrows": words(
      ConnectorEnds.allCases.map(\.word),
      """
      Which ends of a plain connector have a head: end (when left out), none or both. Only \
      a plain connector takes it; other kinds have their own.
      """,
    ),
  ]

  static let node = schema(
    properties: nodeFields.merging([
      "id": string(
        """
        A readable id for the new item: lowercase letters, digits and hyphens. Left out, it \
        is made from the name (Orders DB gives orders-db), with -2, -3 added when taken.
        """,
      ),
    ]) { field, _ in field },
    required: ["kind", "name"],
  )

  static let edge = schema(
    properties: edgeFields,
    required: ["from", "to", "kind"],
  )

  static let note = schema(
    properties: [
      "text": string("The note's words: a remark or a question for the person."),
      "about": string("The id of the box or arrow the note is about. Left out, the note is free."),
    ],
    required: ["text"],
  )

  // MARK: - Schema helpers

  static func schema(
    properties: [String: Value],
    required: [String],
  ) -> Value {
    .object([
      "type": .string("object"),
      "properties": .object(properties),
      "required": .array(required.map(Value.string)),
      "additionalProperties": .bool(false),
    ])
  }

  static func string(_ description: String) -> Value {
    .object([
      "type": .string("string"),
      "description": .string(description),
    ])
  }

  static func nullableString(_ description: String) -> Value {
    .object([
      "type": .array([.string("string"), .string("null")]),
      "description": .string(description),
    ])
  }

  static func boolean(_ description: String) -> Value {
    .object([
      "type": .string("boolean"),
      "description": .string(description),
    ])
  }

  static func array(
    of items: Value,
    _ description: String,
  ) -> Value {
    .object([
      "type": .string("array"),
      "description": .string(description),
      "items": items,
    ])
  }

  static func words(
    _ allowed: [String],
    _ description: String,
  ) -> Value {
    .object([
      "type": .string("string"),
      "enum": .array(allowed.map(Value.string)),
      "description": .string(description),
    ])
  }

  static func annotations(
    _ title: String,
    isReadOnly: Bool = false,
    isDestructive: Bool = false,
    isIdempotent: Bool,
  ) -> Tool.Annotations {
    .init(
      title: title,
      readOnlyHint: isReadOnly,
      destructiveHint: isDestructive,
      idempotentHint: isIdempotent,
      openWorldHint: false,
    )
  }
}
