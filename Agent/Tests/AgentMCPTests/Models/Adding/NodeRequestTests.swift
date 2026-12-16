import CoreDiagram
import CorePresets
import MCP
import Testing
@testable import AgentMCP

struct NodeRequestTests {
  @Test
  func `name, tech and description become the title, subtitle and detail`() throws {
    let request = try NodeRequest([
      "kind": "service",
      "name": "Orders API",
      "tech": "Swift",
      "description": "Takes orders",
      "parent": "backend",
    ])

    let shape = try request.makeShape(id: identifier("api"))

    #expect(shape.title == "Orders API")
    #expect(shape.subtitle == "Swift")
    #expect(shape.detail == "Takes orders")
    #expect(try shape.container == identifier("backend"))
    #expect(ShapePreset(describing: shape) == .service)
  }

  @Test(arguments: ["rectangle", "rounded", "ellipse", "diamond", "text"])
  func `a plain shape with a tech is refused`(kind: String) {
    #expect(throws: NodeRefusal.techOnPlainShape(name: "Step", kind: kind)) {
      try NodeRequest(["kind": .string(kind), "name": "Step", "tech": "Swift"])
    }
  }

  @Test(arguments: ["person", "service", "datastore", "group"])
  func `a box or group with a colour is refused`(kind: String) {
    #expect(throws: NodeRefusal.colorOnBox(name: "Thing", kind: kind)) {
      try NodeRequest(["kind": .string(kind), "name": "Thing", "color": "red"])
    }
  }

  @Test
  func `a plain shape takes its colour, and a status is shown as a badge`() throws {
    let request = try NodeRequest([
      "kind": "diamond",
      "name": "Paid?",
      "color": "orange",
      "status": "removed",
    ])

    let shape = try request.makeShape(id: identifier("paid"))

    #expect(ColorName(describing: shape) == .orange)
    #expect(BadgePreset(describing: shape) == .removed)
    #expect(shape.isCrossedOut)
  }

  @Test
  func `status existing is no badge at all`() throws {
    let request = try NodeRequest(["kind": "service", "name": "API", "status": "existing"])

    let shape = try request.makeShape(id: identifier("api"))

    #expect(shape.badge == nil)
    #expect(!shape.isCrossedOut)
  }

  @Test
  func `an id is the one given, or one made from the name that is free`() throws {
    let taken = try ShapePreset.service.makeShape(
      id: identifier("orders-db"),
      title: "",
      subtitle: "",
      detail: "",
      container: nil,
    )
    let diagram = try Diagram(
      title: "",
      direction: .down,
      shapes: [taken],
      connectors: [],
      notes: [],
    )

    let made = try NodeRequest(["kind": "datastore", "name": "Orders DB"])
    let given = try NodeRequest(["kind": "datastore", "name": "Orders DB", "id": "main-db"])

    #expect(try made.identifier(in: diagram).rawValue == "orders-db-2")
    #expect(try given.identifier(in: diagram).rawValue == "main-db")
  }

  @Test
  func `a given id that is not well formed is refused by the core's rule`() throws {
    let request = try NodeRequest(["kind": "service", "name": "API", "id": "Not An Id"])

    #expect(throws: DiagramError.invalidIdentifier("Not An Id")) {
      try request.identifier(in: Diagram(title: "", direction: .down))
    }
  }
}
