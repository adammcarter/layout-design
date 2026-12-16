import CoreDiagram
import CoreGeometry
import CorePresets
import MCP
import Testing
@testable import AgentMCP

struct DiagramReadoutTests {
  @Test
  func `a box reads back in the agent's words`() throws {
    var api = try ShapePreset.service.makeShape(
      id: identifier("api"),
      title: "Orders API",
      subtitle: "Swift",
      detail: "Takes orders",
      container: identifier("backend"),
    )
    BadgePreset.new.apply(to: &api)
    let backend = try group("backend")
    let diagram = try Diagram(
      title: "Shop",
      direction: .right,
      shapes: [backend, api],
      connectors: [],
      notes: [],
    )

    let readout = DiagramReadout.value(of: diagram)

    #expect(readout.objectValue?["title"] == "Shop")
    #expect(readout.objectValue?["direction"] == "right")
    #expect(try node(1, of: readout) == [
      "id": "api",
      "kind": "service",
      "name": "Orders API",
      "tech": "Swift",
      "description": "Takes orders",
      "parent": "backend",
      "status": "new",
    ])
    #expect(try node(0, of: readout) == ["id": "backend", "kind": "group", "name": "Backend"])
  }

  @Test
  func `a coloured plain shape reads its colour, and a box in its kind's look reads none`() throws {
    var shape = try ShapePreset.rounded.makeShape(
      id: identifier("idea"),
      title: "Idea",
      subtitle: "",
      detail: "",
      container: nil,
    )
    ColorName.yellow.apply(to: &shape)
    let box = try ShapePreset.datastore.makeShape(
      id: identifier("db"),
      title: "DB",
      subtitle: "",
      detail: "",
      container: nil,
    )
    let diagram = try Diagram(
      title: "",
      direction: .down,
      shapes: [shape, box],
      connectors: [],
      notes: [],
    )

    let readout = DiagramReadout.value(of: diagram)

    #expect(try node(0, of: readout).objectValue?["color"] == "yellow")
    #expect(try node(1, of: readout).objectValue?["color"] == nil)
  }

  @Test(arguments: [
    (ShapeForm.rectangle, "rectangle"),
    (.ellipse, "ellipse"),
    (.diamond, "diamond"),
    (.frame, "group"),
    (.textOnly, "text"),
  ])
  func `a shape no preset made reads back as its plain form`(
    form: ShapeForm,
    word: String,
  ) throws {
    let shape = try DiagramShape(
      id: identifier("plain"),
      form: form,
      title: "Plain",
      subtitle: "",
      detail: "",
      icon: nil,
      fill: nil,
      outline: DiagramStroke(color: nil, width: 1, pattern: .solid),
      cornerRadius: 0,
      badge: nil,
      isCrossedOut: false,
      container: nil,
      position: nil,
      size: nil,
      presetName: nil,
    )

    #expect(DiagramReadout.kind(of: shape) == word)
  }

  @Test
  func `arrows read their kind, label, ends, status, and as plain with no preset`() throws {
    var call = try ConnectorPreset.async.makeConnector(
      id: identifier("a--b"),
      from: identifier("a"),
      to: identifier("b"),
      label: "orders",
      subtitle: "",
    )
    BadgePreset.removed.apply(to: &call)
    var line = try ConnectorPreset.plain.makeConnector(
      id: identifier("b--a"),
      from: identifier("b"),
      to: identifier("a"),
      label: "",
      subtitle: "",
    )
    ConnectorEnds.both.apply(to: &line)
    line.presetName = nil
    let diagram = try Diagram(
      title: "",
      direction: .down,
      shapes: [box("a"), box("b")],
      connectors: [call, line],
      notes: [],
    )

    let edges = DiagramReadout.value(of: diagram).objectValue?["edges"]

    #expect(edges == [
      [
        "id": "a--b",
        "from": "a",
        "to": "b",
        "kind": "async",
        "label": "orders",
        "status": "removed",
      ],
      ["id": "b--a", "from": "b", "to": "a", "kind": "plain", "arrows": "both"],
    ])
  }

  @Test
  func `an arrow's tech is its subtitle`() throws {
    let call = try ConnectorPreset.sync.makeConnector(
      id: identifier("a--b"),
      from: identifier("a"),
      to: identifier("b"),
      label: "orders",
      subtitle: "gRPC",
    )
    let diagram = try Diagram(
      title: "",
      direction: .down,
      shapes: [box("a"), box("b")],
      connectors: [call],
      notes: [],
    )

    let edges = DiagramReadout.value(of: diagram).objectValue?["edges"]

    #expect(edges == [
      ["id": "a--b", "from": "a", "to": "b", "kind": "sync", "label": "orders", "tech": "gRPC"],
    ])
  }

  @Test
  func `the JSON is compact: one line, no padding`() throws {
    let diagram = try Diagram(
      title: "Shop",
      direction: .down,
      shapes: [box("a")],
      connectors: [],
      notes: [],
    )

    let json = DiagramReadout.json(of: diagram)

    #expect(json == """
    {"direction":"down","edges":[],"nodes":[{"id":"a","kind":"service","name":"a"}],\
    "notes":[],"title":"Shop"}
    """)
  }

  @Test
  func `notes read their text and what they are about`() throws {
    let diagram = try Diagram(
      title: "",
      direction: .down,
      shapes: [box("a")],
      connectors: [],
      notes: [
        DiagramNote(
          id: identifier("note-1"),
          text: "Slow",
          pinnedTo: identifier("a"),
          position: nil,
        ),
        DiagramNote(id: identifier("note-2"), text: "Free", pinnedTo: nil, position: nil),
      ],
    )

    let notes = DiagramReadout.value(of: diagram).objectValue?["notes"]

    #expect(notes == [
      ["id": "note-1", "text": "Slow", "about": "a"],
      ["id": "note-2", "text": "Free"],
    ])
  }

  @Test
  func `never gives a position or a size`() throws {
    var placed = try box("a")
    placed.position = DiagramPosition(point: Point(x: 10, y: 20), isPlacedByPerson: true)
    placed.size = Size(width: 200, height: 90)
    let note = try DiagramNote(
      id: identifier("note-1"),
      text: "Here",
      pinnedTo: nil,
      position: DiagramPosition(point: Point(x: 5, y: 5), isPlacedByPerson: false),
    )
    let diagram = try Diagram(
      title: "",
      direction: .down,
      shapes: [placed],
      connectors: [],
      notes: [note],
    )

    let keys = allKeys(in: DiagramReadout.value(of: diagram))

    #expect(keys.isDisjoint(with: ["position", "size", "point", "x", "y", "width", "height"]))
    #expect(!DiagramReadout.json(of: diagram).contains("200"))
  }

  @Test
  func `the summary counts boxes, groups, arrows and notes`() throws {
    let diagram = try Diagram(
      title: "",
      direction: .down,
      shapes: [group("g"), box("a"), box("b")],
      connectors: [
        ConnectorPreset.sync.makeConnector(
          id: identifier("a--b"),
          from: identifier("a"),
          to: identifier("b"),
          label: "",
          subtitle: "",
        ),
      ],
      notes: [],
    )

    #expect(DiagramReadout.summary(of: diagram) == "2 boxes, 1 group, 1 arrow and 0 notes")
  }

  private func box(_ name: String) throws -> DiagramShape {
    try ShapePreset.service.makeShape(
      id: identifier(name),
      title: name,
      subtitle: "",
      detail: "",
      container: nil,
    )
  }

  private func group(_ name: String) throws -> DiagramShape {
    try ShapePreset.group.makeShape(
      id: identifier(name),
      title: name.prefix(1).uppercased() + name.dropFirst(),
      subtitle: "",
      detail: "",
      container: nil,
    )
  }

  private func node(
    _ index: Int,
    of readout: Value,
  ) throws -> Value {
    let nodes = try #require(readout.objectValue?["nodes"]?.arrayValue)
    return nodes[index]
  }

  private func allKeys(in value: Value) -> Set<String> {
    switch value {
    case let .object(fields):
      Set(fields.keys).union(fields.values.flatMap(allKeys(in:)))
    case let .array(items):
      Set(items.flatMap(allKeys(in:)))
    default:
      []
    }
  }
}
