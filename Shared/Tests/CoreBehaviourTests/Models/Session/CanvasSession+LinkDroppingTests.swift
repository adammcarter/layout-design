import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct CanvasSessionLinkDroppingTests {
  /// The middle of `b` in `LinkSample.boxes()`.
  private static let overB = Point(x: 550, y: 150)

  @Test
  func `a release over another box holds one arrow made from the template, with a readable id`(
  ) throws {
    let diagram = try LinkSample.boxes()
    var session = try LinkSample.session()

    try session.dropLink(from: "a", at: Self.overB, of: diagram)

    #expect(session.isAwaitingSave)
    #expect(try session.edits(on: diagram) == [.addConnector(LinkSample.made(
      "a--b",
      from: "a",
      to: "b",
    ))])
    #expect(session.link == nil)
  }

  @Test
  func `the batch pins every shape and note with no saved place where it was`() throws {
    let diagram = try LinkSample.boxes().applying([
      .addShape(Sample.shape("d")),
      .addNote(Sample.note("note-1", pinnedTo: "c")),
      .addNote(Sample.note("note-2", pinnedTo: "a", at: Point(x: 120, y: 20))),
    ])
    let scene = DragSample.scene(of: diagram)
    let frameOfD = try DragSample.frame(of: "d", in: scene)
    let card = try #require(scene.notes.first { $0.id.rawValue == "note-1" }?.frame)
    var session = try LinkSample.session()

    try session.dropLink(from: "a", at: Self.overB, of: diagram)

    #expect(try session.edits(on: diagram) == [
      .addConnector(LinkSample.made("a--b", from: "a", to: "b")),
      DragSample.move("d", to: frameOfD.origin, byPerson: false),
      .move(
        Sample.identifier("note-1"),
        to: DiagramPosition(point: card.origin, isPlacedByPerson: false),
      ),
    ])
  }

  @Test
  func `a second arrow between the same two boxes gets the next id`() throws {
    let diagram = try LinkSample.boxes(connectors: [Sample.connector("a--b", from: "a", to: "b")])
    var session = try LinkSample.session()

    try session.dropLink(from: "a", at: Self.overB, of: diagram)

    #expect(try session.edits(on: diagram) == [.addConnector(LinkSample.made(
      "a--b-2",
      from: "a",
      to: "b",
    ))])
  }

  @Test
  func `once the store saved it, the new arrow alone is selected, and settling ends the link`(
  ) throws {
    let diagram = try LinkSample.boxes()
    var session = try LinkSample.session()
    try session.dropLink(from: "a", at: Self.overB, of: diagram)
    let edits = session.edits(on: diagram)

    session.saved(edits)
    session.settle()

    #expect(try session.selection == [Sample.identifier("a--b")])
    #expect(!session.isLinking)
    #expect(!session.isAwaitingSave)
  }

  @Test
  func `a saved drag selects nothing new`() throws {
    let diagram = try LinkSample.boxes()
    var session = try LinkSample.session()
    session.drop(
      from: ResizeSample.frame.center,
      through: [Point(x: 200, y: 300)],
      of: diagram,
    )
    let edits = session.edits(on: diagram)
    try #require(!edits.isEmpty)

    session.saved(edits)

    #expect(try session.selection == [Sample.identifier("a")])
  }

  @Test(arguments: [
    Point(x: 420, y: 300),
    Point(x: 760, y: 320),
    Point(x: -500, y: -500),
    Point(x: 200, y: 150),
  ])
  func `a release over empty canvas, a lone note, the source or outside adds nothing`(
    point: Point,
  ) throws {
    let diagram = try LinkSample.boxes(notes: [Sample.note("note-1", at: Point(x: 740, y: 300))])
    let scene = DragSample.scene(of: diagram)
    if point == Point(x: 760, y: 320) {
      let note = try Sample.identifier("note-1")
      try #require(scene.item(at: point) == note)
    }
    var session = try LinkSample.session()

    try session.dropLink(from: "a", at: point, of: diagram)

    #expect(session.edits(on: diagram).isEmpty)
    #expect(!session.isAwaitingSave)
    #expect(!session.isLinking)
    #expect(try session.selection == [Sample.identifier("a")])
    #expect(try scene.selecting(session.selection).linkDot?.shape == Sample.identifier("a"))
  }

  @Test
  func `with no template an arrow is drawn but nothing is saved`() throws {
    let diagram = try LinkSample.boxes()
    let scene = DragSample.scene(of: diagram)
    var session = CanvasSession()
    try session.link(from: "a", through: [Self.overB], of: diagram)
    #expect(try session.link?.target == Sample.identifier("b"))

    session.handle(.released(point: Self.overB), on: scene, of: diagram)

    #expect(session.edits(on: diagram).isEmpty)
    #expect(!session.isAwaitingSave)
    #expect(!session.isLinking)
    #expect(try session.selection == [Sample.identifier("a")])
  }

  @Test
  func `on a diagram never dragged, the dropped arrow moves no box and no note`() throws {
    let diagram = try DragSample.arranged(.right)
    let before = DragSample.scene(of: diagram)
    var session = try LinkSample.session()

    try session.dropLink(from: "c", at: DragSample.middle(of: "e", in: before), of: diagram)
    let after = DragSample.scene(of: session.shown(diagram))

    #expect(try session.edits(on: diagram).first == .addConnector(LinkSample.made(
      "c--e",
      from: "c",
      to: "e",
    )))
    #expect(after.connectors.count == before.connectors.count + 1)
    #expect(Sample.frames(in: after) == Sample.frames(in: before))
    #expect(after.notes.map(\.frame) == before.notes.map(\.frame))
  }

  @Test
  func `a press while the arrow's save is awaited is ignored`() throws {
    let diagram = try LinkSample.boxes()
    let scene = DragSample.scene(of: diagram)
    var session = try LinkSample.session()
    try session.dropLink(from: "a", at: Self.overB, of: diagram)
    let dropped = session

    session.click(at: Point(x: 420, y: 300), on: scene, of: diagram)

    #expect(session == dropped)
  }
}
