import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct CanvasSessionDroppingTests {
  /// The placed diagram less the named shapes.
  private static func placed(without names: [String]) throws -> Diagram {
    var diagram = try DragSample.placed()
    for name in names {
      diagram = try diagram.applying([.remove(Sample.identifier(name))])
    }
    return diagram
  }

  @Test
  func `a drop puts the shapes where the release is, and awaits the save`() throws {
    let diagram = try DragSample.placed()
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.middle(of: "a", in: scene)
    var session = CanvasSession()
    session.drag(from: start, through: [DragSample.point(start, movedBy: 40, 0)], of: diagram)

    // At (60, 70) no line of `a` is within the reach of a line of `b` or `c`.
    session.handle(
      .released(point: DragSample.point(start, movedBy: 60, 70)),
      on: scene,
      of: diagram,
    )

    #expect(session.isAwaitingSave)
    #expect(try session.edits(on: diagram) == [DragSample.move("a", to: Point(x: 60, y: 70))])
  }

  @Test(arguments: [false, true])
  func `a drop with no travel, or back where it started, saves nothing`(
    wentAway: Bool,
  ) throws {
    let diagram = try DragSample.placed()
    let start = try DragSample.middle(of: "a", in: DragSample.scene(of: diagram))
    var session = CanvasSession()

    session.drop(
      from: start,
      through: wentAway ? [DragSample.point(start, movedBy: 80, 40), start] : [start],
      of: diagram,
    )

    #expect(session.edits(on: diagram).isEmpty)
    #expect(!session.isAwaitingSave)
    #expect(session.shown(diagram) == diagram)
  }

  @Test
  func `dragged shapes are saved as placed by a person, and held ones are not`() throws {
    let diagram = try Diagram(
      title: "Mixed",
      direction: .down,
      shapes: [
        Sample.box("a", x: 0),
        Sample.shape("b"),
        Sample.shape("c"),
      ],
      connectors: [Sample.connector("a--b", from: "a", to: "b")],
      notes: [],
    )
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.middle(of: "a", in: scene)
    var session = CanvasSession()

    session.drop(from: start, through: [DragSample.point(start, movedBy: 10, 10)], of: diagram)

    let placed = session.edits(on: diagram).compactMap { edit -> (String, Bool)? in
      guard case let .move(identifier, position) = edit, let position else {
        return nil
      }

      return (identifier.rawValue, position.isPlacedByPerson)
    }
    #expect(placed.map(\.0) == ["a", "b", "c"])
    #expect(placed.map(\.1) == [true, false, false])
  }

  @Test
  func `a press while the drop awaits its save is ignored`() throws {
    let diagram = try DragSample.placed()
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.middle(of: "a", in: scene)
    var session = CanvasSession()
    session.drop(from: start, through: [DragSample.point(start, movedBy: 30, 0)], of: diagram)
    try #require(session.isAwaitingSave)
    let dropped = session

    try session.handle(
      .pressed(
        point: DragSample.middle(of: "b", in: scene),
        slop: CanvasSession.slop,
        extending: false,
      ),
      on: scene,
      of: diagram,
    )

    #expect(session == dropped)
  }

  @Test(arguments: [false, true])
  func `a move or a release after the drop changes nothing while it awaits its save`(
    isRelease: Bool,
  ) throws {
    let diagram = try DragSample.placed()
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.middle(of: "a", in: scene)
    var session = CanvasSession()
    session.drop(from: start, through: [DragSample.point(start, movedBy: 30, 0)], of: diagram)
    let dropped = session
    let later = DragSample.point(start, movedBy: 90, 45)

    session.handle(isRelease ? .released(point: later) : .moved(to: later), on: scene, of: diagram)

    #expect(session == dropped)
  }

  @Test
  func `once settled, the stored diagram shows and a move or a release does nothing`(
  ) throws {
    let diagram = try DragSample.placed()
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.middle(of: "a", in: scene)
    var session = CanvasSession()
    session.drop(from: start, through: [DragSample.point(start, movedBy: 30, 0)], of: diagram)

    session.settle()
    session.handle(.moved(to: DragSample.point(start, movedBy: 90, 0)), on: scene, of: diagram)
    session.handle(
      .released(point: DragSample.point(start, movedBy: 90, 0)),
      on: scene,
      of: diagram,
    )

    #expect(!session.isAwaitingSave)
    #expect(session.edits(on: diagram).isEmpty)
    #expect(session.shown(diagram) == diagram)
  }

  @Test
  func `the pressed box removed during the drag ends it, and the rest of the gesture does nothing`(
  ) throws {
    let diagram = try DragSample.placed()
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.middle(of: "a", in: scene)
    var session = CanvasSession()
    try session.click(at: DragSample.middle(of: "a", in: scene), on: scene, of: diagram)
    try session.click(
      at: DragSample.middle(of: "b", in: scene),
      extending: true,
      on: scene,
      of: diagram,
    )
    session.drag(from: start, through: [DragSample.point(start, movedBy: 30, 0)], of: diagram)
    let withoutA = try Self.placed(without: ["a"])

    session.follow(withoutA)
    session.handle(.moved(to: DragSample.point(start, movedBy: 60, 0)), on: scene, of: withoutA)
    session.handle(
      .released(point: DragSample.point(start, movedBy: 60, 0)),
      on: scene,
      of: withoutA,
    )

    #expect(session.edits(on: withoutA).isEmpty)
    #expect(!session.isAwaitingSave)
    #expect(session.shown(withoutA) == withoutA)
    #expect(try session.selection == Sample.identifiers(["b"]))
  }

  @Test
  func `another dragged box removed during the drag leaves it, and the drag goes on`() throws {
    let diagram = try DragSample.placed()
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.middle(of: "a", in: scene)
    var session = CanvasSession()
    try session.click(at: DragSample.middle(of: "a", in: scene), on: scene, of: diagram)
    try session.click(
      at: DragSample.middle(of: "b", in: scene),
      extending: true,
      on: scene,
      of: diagram,
    )
    session.drag(from: start, through: [DragSample.point(start, movedBy: 30, 0)], of: diagram)
    let withoutB = try Self.placed(without: ["b"])

    session.follow(withoutB)
    session.handle(.moved(to: DragSample.point(start, movedBy: 50, 0)), on: scene, of: withoutB)

    #expect(try session.edits(on: withoutB) == [DragSample.move("a", to: Point(x: 50, y: 0))])
  }

  @Test
  func `a held box removed during the drag leaves the batch, and the drag goes on`() throws {
    let diagram = try Diagram(
      title: "Loose",
      direction: .down,
      shapes: [Sample.shape("a"), Sample.shape("b"), Sample.shape("c")],
      connectors: [],
      notes: [],
    )
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.middle(of: "a", in: scene)
    var session = CanvasSession()
    session.drag(from: start, through: [DragSample.point(start, movedBy: 30, 0)], of: diagram)
    let withoutB = try diagram.applying([.remove(Sample.identifier("b"))])

    session.follow(withoutB)

    let edits = session.edits(on: withoutB)
    #expect(edits.count == 2)
    #expect(try !edits.contains { edit in
      if case let .move(identifier, _) = edit {
        return try identifier == Sample.identifier("b")
      }
      return false
    })
  }

  @Test
  func `a dragged box moved by an outside change stays where the drag puts it`() throws {
    let diagram = try DragSample.placed()
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.middle(of: "a", in: scene)
    var session = CanvasSession()
    session.drag(from: start, through: [DragSample.point(start, movedBy: 30, 0)], of: diagram)
    let movedOutside = try diagram.applying([DragSample.move("a", to: Point(x: 500, y: 500))])

    session.follow(movedOutside)

    #expect(try session.edits(on: movedOutside) == [DragSample.move("a", to: Point(x: 30, y: 0))])
    let shown = DragSample.scene(of: session.shown(movedOutside))
    #expect(try DragSample.frame(of: "a", in: shown).origin == Point(x: 30, y: 0))
  }
}
