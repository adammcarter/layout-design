import CorePresets
import MCP
import Testing
@testable import AgentMCP

/// The catalogue is a value, so its conventions are checked without a server or a client.
struct AgentToolCatalogueTests {
  @Test
  func `set_mermaid takes the diagram and the text, and may take an id and a title`() throws {
    let schema = try #require(AgentToolCatalogue.tool(for: .setMermaid).inputSchema.objectValue)
    let properties = try #require(schema["properties"]?.objectValue)

    #expect(schema["required"] == ["diagram", "source"])
    #expect(properties.keys.sorted() == ["diagram", "id", "source", "title"])
    for field in ["source", "id", "title"] {
      #expect(properties[field]?.objectValue?["type"] == "string", "\(field)")
    }
  }

  @Test
  func `set_mermaid says when to use a block, that it is refused when Mermaid cannot draw it`() {
    let description = AgentToolCatalogue.tool(for: .setMermaid).description ?? ""

    #expect(description.contains("sequence"))
    #expect(description.contains("state machine"))
    #expect(description.contains("data model"))
    #expect(description.contains("never architecture"))
    #expect(description.contains("no arrow"))
    #expect(description.contains("Mermaid's own message"))
    #expect(description.contains("get_picture"))
  }

  @Test
  func `the other tools say what they do with Mermaid blocks`() {
    let set = AgentToolCatalogue.tool(for: .setDiagram).description ?? ""
    let get = AgentToolCatalogue.tool(for: .getDiagram).description ?? ""
    let remove = AgentToolCatalogue.tool(for: .removeItems).description ?? ""
    let picture = AgentToolCatalogue.tool(for: .getPicture).description ?? ""

    #expect(set.contains("Mermaid blocks are kept"))
    #expect(get.contains("mermaid"))
    #expect(remove.contains("Mermaid block"))
    #expect(picture.contains("Mermaid blocks"))
  }

  private var annotations: [String: Tool.Annotations] {
    Dictionary(uniqueKeysWithValues: AgentToolCatalogue.tools.map { tool in
      (tool.name, tool.annotations)
    })
  }

  @Test
  func `serves the drawing tools, in order`() {
    #expect(AgentToolCatalogue.tools.map(\.name) == [
      "open_diagram", "list_diagrams", "get_diagram", "set_diagram", "add_nodes", "update_node",
      "add_edges", "update_edge", "add_note", "remove_items", "set_mermaid", "get_changes",
      "close_diagram", "get_picture",
    ])
  }

  @Test
  func `every tool describes itself and has a plain title`() {
    for tool in AgentToolCatalogue.tools {
      #expect(!(tool.description ?? "").isEmpty, "\(tool.name) has no description")
      #expect(!(tool.title ?? "").isEmpty, "\(tool.name) has no title")
      #expect(tool.annotations.title == tool.title)
    }
  }

  @Test
  func `no tool name repeats the server's own name`() {
    for tool in AgentToolCatalogue.tools {
      #expect(!tool.name.contains(AgentMCPServer.name))
    }
  }

  @Test
  func `every object in every schema refuses an argument it never declared`() {
    for tool in AgentToolCatalogue.tools {
      let objects = objectSchemas(in: tool.inputSchema)
      #expect(!objects.isEmpty)
      for object in objects {
        #expect(object["additionalProperties"] == .bool(false), "\(tool.name)")
      }
    }
  }

  @Test(arguments: [
    ("open_diagram", false, false, true),
    ("list_diagrams", true, false, true),
    ("get_diagram", true, false, true),
    ("set_diagram", false, true, true),
    ("add_nodes", false, false, false),
    ("update_node", false, false, true),
    ("add_edges", false, false, false),
    ("update_edge", false, false, true),
    ("add_note", false, false, false),
    ("remove_items", false, true, true),
    ("set_mermaid", false, false, false),
    ("get_changes", true, false, false),
    ("close_diagram", false, false, true),
    ("get_picture", true, false, true),
  ])
  func `each tool says truly whether it reads, destroys, or may be sent twice`(
    name: String,
    isReadOnly: Bool,
    isDestructive: Bool,
    isIdempotent: Bool,
  ) throws {
    let tool = try #require(annotations[name])

    #expect(tool.readOnlyHint == isReadOnly)
    #expect(tool.destructiveHint == isDestructive)
    #expect(tool.idempotentHint == isIdempotent)
  }

  @Test
  func `no tool reaches outside the project`() {
    for tool in AgentToolCatalogue.tools {
      #expect(tool.annotations.openWorldHint == false, "\(tool.name)")
    }
  }

  @Test
  func `no tool takes a position or a size, anywhere in its schema`() {
    for tool in AgentToolCatalogue.tools {
      let names = objectSchemas(in: tool.inputSchema).flatMap { object in
        object["properties"]?.objectValue?.keys.map(\.self) ?? []
      }
      #expect(
        Set(names).isDisjoint(with: ["position", "size", "x", "y", "width", "height"]),
        "\(tool.name)",
      )
    }
  }

  @Test
  func `arrows offer every kind and arrowhead word, and every status word with existing`(
  ) throws {
    let edge = try properties(of: .addEdges, at: ["edges"])
    let update = try properties(of: .updateEdge, at: [])

    #expect(edge["kind"]?.objectValue?["enum"] == words(ConnectorPreset.allCases.map(\.word)))
    #expect(edge["arrows"]?.objectValue?["enum"] == ["end", "none", "both"])
    #expect(edge["status"]?.objectValue?["enum"] == statuses)
    #expect(update["status"]?.objectValue?["enum"] == statuses)
    #expect(update["arrows"]?.objectValue?["enum"] == ["end", "none", "both"])
  }

  @Test
  func `an arrow needs its ends and kind; update_node and update_edge need only an id`(
  ) throws {
    let edges = try #require(schema(of: .addEdges, at: ["edges"]))

    #expect(edges["required"] == ["from", "to", "kind"])
    #expect(AgentToolCatalogue.tool(for: .updateNode).inputSchema.objectValue?["required"] == [
      "diagram", "id",
    ])
    #expect(AgentToolCatalogue.tool(for: .updateEdge).inputSchema.objectValue?["required"] == [
      "diagram", "id",
    ])
  }

  @Test
  func `update_node takes a null parent, and set_diagram notes take only text and about`(
  ) throws {
    let update = try properties(of: .updateNode, at: [])
    let notes = try properties(of: .setDiagram, at: ["notes"])

    #expect(update["parent"]?.objectValue?["type"] == ["string", "null"])
    #expect(Set(notes.keys) == ["text", "about"])
    #expect(try properties(of: .setDiagram, at: ["nodes"]) == nodeProperties())
    #expect(try properties(of: .setDiagram, at: ["edges"]) == properties(
      of: .addEdges,
      at: ["edges"],
    ))
  }

  @Test
  func `remove_items and set_diagram say they destroy`() {
    let remove = AgentToolCatalogue.tool(for: .removeItems).description ?? ""
    let set = AgentToolCatalogue.tool(for: .setDiagram).description ?? ""

    #expect(remove.contains("Destructive"))
    #expect(set.contains("Destructive"))
  }

  @Test
  func `add_nodes offers every kind, status and colour word the presets know`() throws {
    let node = try nodeProperties()

    #expect(node["kind"]?.objectValue?["enum"] == words(ShapePreset.allCases.map(\.word)))
    #expect(node["status"]?.objectValue?["enum"] == statuses)
    #expect(node["color"]?.objectValue?["enum"] == words(ColorName.allCases.map(\.word)))
  }

  @Test
  func `a node needs a kind and a name, and takes nothing about where it goes`() throws {
    let addNodes = AgentToolCatalogue.tool(for: .addNodes).inputSchema
    let items = try #require(
      addNodes.objectValue?["properties"]?.objectValue?["nodes"]?.objectValue?["items"],
    )

    #expect(items.objectValue?["required"] == ["kind", "name"])
    #expect(try Set(nodeProperties().keys) == [
      "id", "kind", "name", "tech", "description", "parent", "status", "color",
    ])
  }

  @Test
  func `get_diagram says it never gives positions, and add_nodes says never to send them`() {
    let get = AgentToolCatalogue.tool(for: .getDiagram).description ?? ""
    let add = AgentToolCatalogue.tool(for: .addNodes).description ?? ""

    #expect(get.contains("NEVER gives positions"))
    #expect(add.contains("Never send positions"))
  }

  @Test
  func `get_changes and close_diagram take only the diagram's name`() {
    for name in NewsToolName.allCases {
      let schema = AgentToolCatalogue.tool(for: name).inputSchema.objectValue
      #expect(schema?["required"] == ["diagram"], "\(name)")
      #expect(schema?["properties"]?.objectValue?.keys.sorted() == ["diagram"], "\(name)")
    }
  }

  @Test
  func `get_picture takes the diagram's name and a focus of 1 to 50 ids`() throws {
    let schema = try #require(AgentToolCatalogue.tool(for: .getPicture).inputSchema.objectValue)
    let focus = try #require(schema["properties"]?.objectValue?["focus"]?.objectValue)

    #expect(schema["required"] == ["diagram"])
    #expect(schema["properties"]?.objectValue?.keys.sorted() == ["diagram", "focus"])
    #expect(focus["type"] == "array")
    #expect(focus["items"] == ["type": "string"])
    #expect(focus["minItems"] == 1)
    #expect(focus["maxItems"] == 50)
  }

  private var statuses: Value {
    words(["existing"] + BadgePreset.allCases.map(\.word))
  }

  private func nodeProperties() throws -> [String: Value] {
    try properties(of: .addNodes, at: ["nodes"])
  }

  /// The object schema of the tool's input, or of the items of the array at the path.
  private func schema(
    of name: AgentToolName,
    at path: [String],
  ) -> [String: Value]? {
    var object = AgentToolCatalogue.tool(for: name).inputSchema.objectValue
    for key in path {
      object = object?["properties"]?.objectValue?[key]?.objectValue?["items"]?.objectValue
    }
    return object
  }

  private func properties(
    of name: AgentToolName,
    at path: [String],
  ) throws -> [String: Value] {
    try #require(schema(of: name, at: path)?["properties"]?.objectValue)
  }

  private func words(_ words: [String]) -> Value {
    .array(words.map(Value.string))
  }

  private func objectSchemas(in schema: Value) -> [[String: Value]] {
    guard let object = schema.objectValue else {
      return []
    }

    let own = object["type"] == .string("object") ? [object] : []
    let properties = object["properties"]?.objectValue?.values.map(\.self) ?? []
    let items = object["items"].map { item in [item] } ?? []
    return own + (properties + items).flatMap(objectSchemas(in:))
  }
}
