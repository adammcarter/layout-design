import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct CanvasSessionLinkingTests {
  /// Box `a` at (0, 100); a frame `group` 400 square at (400, 0) holding `z` and `y`,
  /// joined by `z--y` across its empty inside; and a note's card on the group's empty inside.
  private static func grouped() throws -> Diagram {
    try Diagram(
      title: "Grouped",
      direction: .right,
      shapes: [
        Sample.box("a", x: 0, y: 100),
        Sample.shape(
          "group",
          form: .frame,
          at: Point(x: 400, y: 0),
          size: Size(width: 400, height: 400),
        ),
        Sample.shape(
          "z",
          at: Point(x: 550, y: 40),
          size: Size(width: 100, height: 40),
          container: "group",
        ),
        Sample.shape(
          "y",
          at: Point(x: 550, y: 300),
          size: Size(width: 100, height: 40),
          container: "group",
        ),
      ],
      connectors: [Sample.connector("z--y", from: "z", to: "y")],
      notes: [Sample.note("note-1", pinnedTo: "group", at: Point(x: 420, y: 150))],
    )
  }

  @Test
  func `the line runs from the dot's centre to the pointer from the first move`() throws {
    let diagram = try LinkSample.boxes()
    var session = try LinkSample.session()
    let start = try session.link(from: "a", through: [], of: diagram)
    let scene = DragSample.scene(of: diagram)
    #expect(start == Point(x: 318, y: 150))
    #expect(session.link == nil)

    session.handle(.moved(to: Point(x: 319, y: 150)), on: scene, of: diagram)
    let first = session.link
    session.handle(.moved(to: Point(x: 380, y: 260)), on: scene, of: diagram)

    #expect(first == SceneLink(start: start, end: Point(x: 319, y: 150), target: nil))
    #expect(session.link == SceneLink(start: start, end: Point(x: 380, y: 260), target: nil))
  }

  @Test
  func `the target is the box under the pointer`() throws {
    let diagram = try LinkSample.boxes()
    var session = try LinkSample.session()

    try session.link(from: "a", through: [Point(x: 550, y: 150)], of: diagram)

    #expect(try session.link?.target == Sample.identifier("b"))
  }

  @Test
  func `the target looks through a note's card and an arrow to the shape under them`() throws {
    let diagram = try Self.grouped()
    let scene = DragSample.scene(of: diagram)
    let line = try #require(scene.connectors.first?.points)
    try #require(line.count >= 2)
    let onLine = Point(x: (line[0].x + line[1].x) / 2, y: (line[0].y + line[1].y) / 2)
    let card = try #require(scene.notes.first?.frame.center)
    let arrow = try Sample.identifier("z--y")
    let note = try Sample.identifier("note-1")
    try #require(scene.item(at: onLine, reach: 2 * CanvasSession.slop) == arrow)
    try #require(scene.item(at: card) == note)

    for point in [onLine, card] {
      var session = try LinkSample.session()
      try session.link(from: "a", through: [point], of: diagram)

      #expect(try session.link?.target == Sample.identifier("group"), "at \(point)")
    }
  }

  @Test
  func `a box inside a group is the target before the group`() throws {
    let diagram = try Self.grouped()
    let scene = DragSample.scene(of: diagram)
    var session = try LinkSample.session()

    try session.link(from: "a", through: [DragSample.middle(of: "z", in: scene)], of: diagram)

    #expect(try session.link?.target == Sample.identifier("z"))
  }

  @Test(arguments: [Point(x: 200, y: 150), Point(x: 420, y: 300), Point(x: -900, y: 4000)])
  func `there is no target over the source or over empty canvas`(point: Point) throws {
    let diagram = try LinkSample.boxes()
    var session = try LinkSample.session()

    try session.link(from: "a", through: [point], of: diagram)

    #expect(session.link?.end == point)
    #expect(session.link?.target == nil)
  }

  @Test
  func `while linking nothing moves, nothing would be saved and no selection changes`() throws {
    let diagram = try LinkSample.boxes()
    var session = try LinkSample.session()

    try session.link(
      from: "a",
      through: [Point(x: 400, y: 300), Point(x: 550, y: 150)],
      of: diagram,
    )

    #expect(session.isLinking)
    #expect(session.edits(on: diagram).isEmpty)
    #expect(session.shown(diagram) == diagram)
    #expect(try session.selection == [Sample.identifier("a")])
  }

  @Test(arguments: [false, true])
  func `a link starts no drag, resize or selection box`(extending: Bool) throws {
    let diagram = try LinkSample.boxes()
    let scene = DragSample.scene(of: diagram)
    var session = try LinkSample.session()
    session.click(at: ResizeSample.frame.center, on: scene, of: diagram)

    session.handle(
      .pressed(point: Point(x: 318, y: 150), slop: CanvasSession.slop, extending: extending),
      on: scene,
      of: diagram,
    )
    session.handle(.moved(to: Point(x: 900, y: 600)), on: scene, of: diagram)

    #expect(session.isLinking)
    #expect(!session.isDragging)
    #expect(!session.isResizing)
    #expect(session.selectionBox == nil)
    #expect(session.guides.isEmpty)
    #expect(try session.selection == [Sample.identifier("a")])
  }

  @Test
  func `the source removed by an outside change ends the link`() throws {
    let diagram = try LinkSample.boxes()
    var session = try LinkSample.session()
    try session.link(from: "a", through: [Point(x: 550, y: 150)], of: diagram)
    let withoutA = try diagram.applying([.remove(Sample.identifier("a"))])
    let scene = DragSample.scene(of: withoutA)

    session.follow(withoutA)
    let ended = session.isLinking
    session.handle(.moved(to: Point(x: 150, y: 420)), on: scene, of: withoutA)
    let shown = session.link
    session.handle(.released(point: Point(x: 150, y: 420)), on: scene, of: withoutA)

    #expect(!ended)
    #expect(shown == nil)
    #expect(!session.isLinking)
    #expect(session.edits(on: withoutA).isEmpty)
    #expect(!session.isAwaitingSave)
  }

  @Test
  func `the target removed by an outside change stops being the target`() throws {
    let diagram = try LinkSample.boxes()
    var session = try LinkSample.session()
    try session.link(from: "a", through: [Point(x: 550, y: 150)], of: diagram)
    let withoutB = try diagram.applying([.remove(Sample.identifier("b"))])

    session.follow(withoutB)

    #expect(session.isLinking)
    #expect(session.link?.end == Point(x: 550, y: 150))
    #expect(session.link?.target == nil)
  }
}
