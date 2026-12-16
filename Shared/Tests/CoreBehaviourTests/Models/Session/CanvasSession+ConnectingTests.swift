import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Connect joins exactly two selected shapes with one arrow from the link template, from the
/// one that comes first along the diagram's flow to the other.
struct CanvasSessionConnectingTests {
  /// Two boxes placed at the points, and the way the diagram flows.
  struct Pair: CustomTestStringConvertible {
    let direction: FlowDirection
    let pointA: Point
    let pointB: Point
    let first: String

    var testDescription: String {
      "flowing \(direction), a at \(pointA), b at \(pointB): from \(first)"
    }
  }

  static func diagram(
    _ direction: FlowDirection,
    places: [String: Point],
    connectors: [DiagramConnector] = [],
  ) throws -> Diagram {
    try Diagram(
      title: "Pair",
      direction: direction,
      shapes: places.keys.sorted().map { name in
        let point = try #require(places[name])
        return try Sample.box(name, x: point.x, y: point.y)
      },
      connectors: connectors,
      notes: [],
    )
  }

  /// A session making arrows from the template with everything in the diagram selected.
  static func selectingAll(
    of diagram: Diagram,
    template: Bool = true,
  ) throws -> CanvasSession {
    var session = template ? try LinkSample.session() : CanvasSession()
    session.selectAll(in: DragSample.scene(of: diagram))
    return session
  }

  @Test(
    arguments: [
      Pair(direction: .right, pointA: Point(x: 300, y: 0), pointB: Point(x: 0, y: 0), first: "b"),
      Pair(
        direction: .right,
        pointA: Point(x: 0, y: 0),
        pointB: Point(x: 300, y: -200),
        first: "a",
      ),
      Pair(direction: .down, pointA: Point(x: 0, y: 200), pointB: Point(x: 300, y: 0), first: "b"),
      Pair(direction: .down, pointA: Point(x: 300, y: 0), pointB: Point(x: 0, y: 200), first: "a"),
      Pair(direction: .right, pointA: Point(x: 0, y: 200), pointB: Point(x: 0, y: 0), first: "b"),
      Pair(direction: .down, pointA: Point(x: 300, y: 0), pointB: Point(x: 0, y: 0), first: "b"),
      Pair(direction: .right, pointA: Point(x: 0, y: 0), pointB: Point(x: 0, y: 0), first: "a"),
      Pair(direction: .down, pointA: Point(x: 0, y: 0), pointB: Point(x: 0, y: 0), first: "a"),
    ],
  )
  func `two shapes are joined from the first along the flow, ties by the other axis then id`(
    pair: Pair,
  ) throws {
    let diagram = try Self.diagram(pair.direction, places: ["a": pair.pointA, "b": pair.pointB])
    let session = try Self.selectingAll(of: diagram)
    try #require(session.selection.count == 2)

    let insertion = try #require(session.connection(on: DragSample.scene(of: diagram), of: diagram))

    let second = pair.first == "a" ? "b" : "a"
    let id = "\(pair.first)--\(second)"
    #expect(insertion.item.rawValue == id)
    #expect(try insertion.edits == [.addConnector(LinkSample.made(
      id,
      from: pair.first,
      to: second,
    ))])
  }

  @Test
  func `a second arrow between the same two gets a readable id of its own, and pins`() throws {
    let diagram = try DragSample.noted(placed: false)
    var session = try CanvasSessionNoteInsertingTests.selecting(["a", "b"], of: diagram)
    session.linkTemplate = try LinkSample.template()

    let insertion = try #require(session.connection(on: DragSample.scene(of: diagram), of: diagram))

    #expect(insertion.item.rawValue == "a--b-2")
    #expect(try insertion.edits.first == .addConnector(LinkSample.made(
      "a--b-2",
      from: "a",
      to: "b",
    )))
    let after = try diagram.applying(insertion.edits)
    #expect(after.shapes.allSatisfy { $0.position != nil })
    #expect(after.notes.allSatisfy { $0.position != nil })
  }

  @Test(arguments: [["a"], ["a", "b", "c"], ["a", "a--b"], ["a", "note-1"]])
  func `anything but exactly two shapes selected connects nothing`(names: [String]) throws {
    let diagram = try DragSample.noted(placed: true)
    var session = try CanvasSessionNoteInsertingTests.selecting(names, of: diagram)
    session.linkTemplate = try LinkSample.template()
    try #require(session.selection.count == names.count)

    #expect(session.connection(on: DragSample.scene(of: diagram), of: diagram) == nil)
  }

  @Test
  func `with no template nothing is connected`() throws {
    let diagram = try Self.diagram(
      .right,
      places: ["a": Point(x: 0, y: 0), "b": Point(x: 300, y: 0)],
    )
    let session = try Self.selectingAll(of: diagram, template: false)
    try #require(session.selection.count == 2)

    #expect(session.connection(on: DragSample.scene(of: diagram), of: diagram) == nil)
  }
}
