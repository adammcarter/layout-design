import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct CanvasSessionResizeDroppingTests {
  @Test
  func `a drop from a right or bottom handle is one resize, and awaits the save`() throws {
    let diagram = try ResizeSample.boxed()
    var session = CanvasSession()

    try session.dropResize("a", from: .bottomRight, by: Point(x: 50, y: 10), of: diagram)

    #expect(session.isAwaitingSave)
    #expect(try session.edits(on: diagram) == [ResizeSample.resize(
      "a",
      to: Size(width: 250, height: 110),
    )])
  }

  @Test
  func `a drop from a left or top handle adds a move by a person to the new place`() throws {
    let diagram = try ResizeSample.boxed()
    var session = CanvasSession()

    try session.dropResize("a", from: .topLeft, by: Point(x: -50, y: 10), of: diagram)

    #expect(try session.edits(on: diagram) == [
      ResizeSample.resize("a", to: Size(width: 250, height: 90)),
      DragSample.move("a", to: Point(x: 50, y: 110)),
    ])
  }

  @Test
  func `the saved box has the size and place the last preview showed`() throws {
    let diagram = try ResizeSample.boxed()
    var session = CanvasSession()
    try session.resize("a", from: .left, by: Point(x: -40, y: 0), of: diagram)
    let preview = DragSample.scene(of: session.shown(diagram))
    let scene = DragSample.scene(of: diagram)
    let start = ResizeSample.point(of: .left, on: ResizeSample.frame)

    session.handle(
      .released(point: DragSample.point(start, movedBy: -40, 0)),
      on: scene,
      of: diagram,
    )
    let saved = try diagram.applying(session.edits(on: diagram))

    #expect(DragSample.scene(of: saved) == preview)
    #expect(try DragSample.frame(of: "a", in: preview) == Rect(
      x: 60,
      y: 100,
      width: 240,
      height: 100,
    ))
  }

  @Test
  func `a drop back where it started saves nothing`() throws {
    let diagram = try ResizeSample.boxed()
    var session = CanvasSession()
    try session.resize("a", from: .right, by: Point(x: 60, y: 0), of: diagram)
    let scene = DragSample.scene(of: diagram)
    let start = ResizeSample.point(of: .right, on: ResizeSample.frame)

    session.handle(.moved(to: start), on: scene, of: diagram)
    session.handle(.released(point: start), on: scene, of: diagram)

    #expect(session.edits(on: diagram).isEmpty)
    #expect(!session.isAwaitingSave)
    #expect(!session.isResizing)
  }

  @Test
  func `a box with no saved size or place gets both, and nothing else moves`() throws {
    let diagram = try DragSample.arranged()
    let before = DragSample.scene(of: diagram)
    let frame = try DragSample.frame(of: "c", in: before)
    var session = CanvasSession()

    try session.resize("c", from: .right, by: Point(x: 60, y: 0), of: diagram)

    let edits = session.edits(on: diagram)
    let resize = try ResizeSample.resize(
      "c",
      to: Size(width: frame.size.width + 60, height: frame.size.height),
    )
    let index = try #require(edits.firstIndex(of: resize))
    #expect(try Array(edits[index...].prefix(2)) == [
      resize,
      DragSample.move("c", to: frame.origin, byPerson: false),
    ])
    let after = DragSample.scene(of: session.shown(diagram))
    #expect(try DragSample.frame(of: "c", in: after) == Rect(
      origin: frame.origin,
      size: Size(width: frame.size.width + 60, height: frame.size.height),
    ))
    for shape in before.shapes where shape.id.rawValue != "c" {
      #expect(
        try DragSample.frame(of: shape.id.rawValue, in: after) == shape.frame,
        "\(shape.id.rawValue)",
      )
    }
    for note in before.notes {
      #expect(
        try DragSample.card(of: note.id.rawValue, in: after) == note.frame,
        "\(note.id.rawValue)",
      )
    }
    let saved = try diagram.applying(edits)
    let wrapping = try Sample.identifiers(["outer", "inner"])
    let unwrapped = saved.shapes.filter { shape in
      !wrapping.contains(shape.id)
    }
    #expect(unwrapped.allSatisfy { $0.position != nil })
    #expect(saved.notes.allSatisfy { $0.position != nil })
  }

  @Test
  func `a frame with its own size resizes, and what it holds stays where it was`() throws {
    let diagram = try DragSample.nested()
    let before = DragSample.scene(of: diagram)
    var session = CanvasSession()

    try session.resize(
      "holder",
      from: .bottomRight,
      by: Point(x: 50, y: 40),
      selectingAt: Point(x: 620, y: 20),
      of: diagram,
    )

    #expect(try ResizeSample.shownFrame(of: "holder", in: session, of: diagram) == Rect(
      x: 600,
      y: 0,
      width: 350,
      height: 240,
    ))
    #expect(try ResizeSample.shownFrame(of: "z", in: session, of: diagram) == DragSample.frame(
      of: "z",
      in: before,
    ))
  }

  @Test(arguments: HandleEdge.allCases)
  func `a wrapping frame cannot be grabbed by a handle`(edge: HandleEdge) throws {
    let diagram = try DragSample.nested()
    let scene = DragSample.scene(of: diagram)
    let inner = try DragSample.frame(of: "inner", in: scene)
    var session = CanvasSession()
    session.click(at: Point(x: inner.minX + 4, y: inner.minY + 4), on: scene, of: diagram)
    let selected = try Sample.identifiers(["inner"])
    try #require(session.selection == selected)

    session.handle(
      .pressed(
        point: ResizeSample.point(of: edge, on: inner),
        slop: CanvasSession.slop,
        extending: false,
      ),
      on: scene,
      of: diagram,
    )

    #expect(!session.isResizing)
  }

  @Test(arguments: HandleEdge.allCases)
  func `a text shape cannot be grabbed by a handle`(edge: HandleEdge) throws {
    let diagram = try DragSample.nested().applying([
      .addShape(Sample.shape("label", form: .textOnly, at: Point(x: 300, y: 500))),
    ])
    let scene = DragSample.scene(of: diagram)
    let label = try DragSample.frame(of: "label", in: scene)
    var session = CanvasSession()
    session.click(at: label.center, on: scene, of: diagram)
    let selected = try Sample.identifiers(["label"])
    try #require(session.selection == selected)

    session.handle(
      .pressed(
        point: ResizeSample.point(of: edge, on: label),
        slop: CanvasSession.slop,
        extending: false,
      ),
      on: scene,
      of: diagram,
    )

    #expect(!session.isResizing)
  }

  @Test
  func `notes on the resized box keep their cards, and their pins still end on it`() throws {
    let diagram = try DragSample.noted(placed: true)
    let before = DragSample.scene(of: diagram)
    var session = CanvasSession()

    try session.resize("a", from: .bottomRight, by: Point(x: 60, y: 30), of: diagram)

    let after = DragSample.scene(of: session.shown(diagram))
    let frame = try DragSample.frame(of: "a", in: after)
    #expect(frame == Rect(x: 0, y: 0, width: 160, height: 70))
    for note in before.notes {
      #expect(
        try DragSample.card(of: note.id.rawValue, in: after) == note.frame,
        "\(note.id.rawValue)",
      )
    }
    let pin = try #require(DragSample.note("note-1", in: after).pin)
    #expect(DragSample.isOnEdge(pin.end, of: frame), "\(pin.end)")
  }

  @Test
  func `the resized box removed by an outside change ends the resize`() throws {
    let diagram = try ResizeSample.boxed()
    var session = CanvasSession()
    try session.resize("a", from: .right, by: Point(x: 60, y: 0), of: diagram)
    let withoutA = try diagram.applying([.remove(Sample.identifier("a"))])

    session.follow(withoutA)
    #expect(!session.isResizing)
    let scene = DragSample.scene(of: withoutA)
    session.handle(.moved(to: Point(x: 500, y: 150)), on: scene, of: withoutA)
    session.handle(.released(point: Point(x: 500, y: 150)), on: scene, of: withoutA)

    #expect(!session.isResizing)
    #expect(!session.isDragging)
    #expect(session.edits(on: withoutA).isEmpty)
    #expect(!session.isAwaitingSave)
  }

  @Test
  func `once settled, the stored diagram shows again`() throws {
    let diagram = try ResizeSample.boxed()
    var session = CanvasSession()
    try session.dropResize("a", from: .right, by: Point(x: 60, y: 0), of: diagram)
    try #require(session.isAwaitingSave)

    session.settle()

    #expect(!session.isResizing)
    #expect(session.shown(diagram) == diagram)
  }

  @Test
  func `a resize holds the window's undo, as a drag does`() throws {
    let diagram = try ResizeSample.boxed()
    var session = CanvasSession()

    try session.resize("a", from: .right, by: .zero, of: diagram)

    #expect(session.isDragging)
  }
}
