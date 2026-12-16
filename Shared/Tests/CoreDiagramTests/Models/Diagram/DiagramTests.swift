import CoreDiagram
import Testing

struct DiagramTests {
  @Test
  func `an empty diagram has a title, a direction and no items`() {
    let diagram = Diagram(
      title: "Checkout",
      direction: .right,
    )

    #expect(diagram.title == "Checkout")
    #expect(diagram.direction == .right)
    #expect(diagram.shapes.isEmpty)
    #expect(diagram.connectors.isEmpty)
    #expect(diagram.notes.isEmpty)
  }

  @Test
  func `a checked empty diagram equals the plain empty one`() throws {
    let checked = try Diagram(
      title: "Checkout",
      direction: .down,
      shapes: [],
      connectors: [],
      notes: [],
    )

    #expect(
      checked == Diagram(
        title: "Checkout",
        direction: .down,
      ),
    )
  }

  @Test
  func `a valid diagram keeps every item in order`() throws {
    let shapes = try [
      Sample.shape("system", form: .frame),
      Sample.shape("inner", form: .frame, container: "system"),
      Sample.shape("api", container: "system"),
      Sample.shape("db", form: .ellipse, container: "inner"),
      Sample.shape("label", form: .textOnly, title: "Label"),
    ]
    let connectors = try [
      Sample.connector("api--db", from: "api", to: "db"),
      Sample.connector("api--api", from: "api", to: "api"),
      Sample.connector("label--system", from: "label", to: "system"),
    ]
    let notes = try [
      Sample.note("note-1", pinnedTo: "api"),
      Sample.note("note-2", pinnedTo: "api--db"),
      Sample.note("note-3"),
    ]

    let diagram = try Diagram(
      title: "Sample",
      direction: .down,
      shapes: shapes,
      connectors: connectors,
      notes: notes,
    )

    #expect(diagram.title == "Sample")
    #expect(diagram.direction == .down)
    #expect(diagram.shapes == shapes)
    #expect(diagram.connectors == connectors)
    #expect(diagram.notes == notes)
  }

  @Test
  func `two diagrams with the same contents are equal`() throws {
    let first = try Sample.diagram(
      shapes: [Sample.shape("a"), Sample.shape("b")],
      connectors: [Sample.connector("a--b", from: "a", to: "b")],
    )
    let second = try Sample.diagram(
      shapes: [Sample.shape("a"), Sample.shape("b")],
      connectors: [Sample.connector("a--b", from: "a", to: "b")],
    )
    let other = try Sample.diagram(
      shapes: [Sample.shape("a"), Sample.shape("b")],
    )

    #expect(first == second)
    #expect(first != other)
  }

  @Test
  func `the shape side limits are 40 and 2000`() {
    #expect(Diagram.minimumShapeSide == 40)
    #expect(Diagram.maximumShapeSide == 2000)
  }
}
