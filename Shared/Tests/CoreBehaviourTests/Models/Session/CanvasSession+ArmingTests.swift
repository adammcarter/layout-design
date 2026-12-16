import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// An arrow armed from the selected box without a button held, as the selection bar's Connect
/// starts one.
struct CanvasSessionArmingTests {
  /// The middle of `b` in `LinkSample.boxes()`.
  private static let overB = Point(x: 550, y: 150)

  /// A session over `LinkSample.boxes()` with `a` selected by a click and an arrow armed from
  /// it at the slop.
  private static func armed(
    slop: Double = CanvasSession.slop,
    of diagram: Diagram,
  ) throws -> CanvasSession {
    let scene = DragSample.scene(of: diagram)
    var session = try LinkSample.session()
    try session.click(at: DragSample.middle(of: "a", in: scene), on: scene, of: diagram)
    try #require(try session.selection == [Sample.identifier("a")])
    session.armLink(slop: slop, on: scene)
    return session
  }

  @Test
  func `armed, the line runs from the dot to each moved pointer, with no button held`() throws {
    let diagram = try LinkSample.boxes()
    let scene = DragSample.scene(of: diagram)
    var session = try Self.armed(of: diagram)
    #expect(session.isLinkArmed)
    #expect(session.isLinking)
    #expect(session.armedLink == nil)
    let start = Point(x: 318, y: 150)

    session.handleArmed(.moved(to: Point(x: 380, y: 260)), on: scene, of: diagram)
    let first = session.armedLink
    session.handleArmed(.moved(to: Self.overB), on: scene, of: diagram)

    #expect(first == SceneLink(start: start, end: Point(x: 380, y: 260), target: nil))
    #expect(try session.armedLink == SceneLink(
      start: start,
      end: Self.overB,
      target: Sample.identifier("b"),
    ))
    #expect(session.edits(on: diagram).isEmpty)
    #expect(!session.isAwaitingSave)
  }

  @Test(arguments: [0.5, 1.5, 6])
  func `the armed line starts where a press grabs the dot at that slop`(slop: Double) throws {
    let diagram = try LinkSample.roomy()
    let scene = DragSample.scene(of: diagram)
    var session = try LinkSample.session()
    try session.click(at: DragSample.middle(of: "a", in: scene), on: scene, of: diagram)
    let centre = try LinkSample.dotCentre(in: scene.selecting(session.selection), slop: slop)
    session.armLink(slop: slop, on: scene)

    session.handleArmed(.moved(to: Point(x: 900, y: 50)), on: scene, of: diagram)

    #expect(session.armedLink?.start == centre)
  }

  @Test
  func `a press on another box saves exactly what a release there saves, and selects the arrow`(
  ) throws {
    let diagram = try LinkSample.boxes().applying([
      .addShape(Sample.shape("d")),
      .addNote(Sample.note("note-1", pinnedTo: "c")),
    ])
    let scene = DragSample.scene(of: diagram)
    var dragged = try LinkSample.session()
    try dragged.dropLink(from: "a", at: Self.overB, of: diagram)
    var session = try Self.armed(of: diagram)
    session.handleArmed(.moved(to: Point(x: 400, y: 300)), on: scene, of: diagram)

    session.handleArmed(
      .pressed(point: Self.overB, slop: CanvasSession.slop, extending: false),
      on: scene,
      of: diagram,
    )

    #expect(session.isAwaitingSave)
    #expect(!session.isLinkArmed)
    let edits = session.edits(on: diagram)
    #expect(edits == dragged.edits(on: diagram))
    #expect(try edits.first == .addConnector(LinkSample.made("a--b", from: "a", to: "b")))
    session.handle(.released(point: Self.overB), on: scene, of: diagram)
    #expect(session.edits(on: diagram) == edits)
    session.saved(edits)
    session.settle()
    #expect(try session.selection == [Sample.identifier("a--b")])
    #expect(!session.isLinking)
  }

  @Test(arguments: [
    Point(x: 420, y: 300),
    Point(x: 200, y: 150),
    Point(x: -500, y: -500),
  ])
  func `a press on empty canvas, on the source or outside ends it, saving nothing`(
    point: Point,
  ) throws {
    let diagram = try LinkSample.boxes()
    let scene = DragSample.scene(of: diagram)
    var session = try Self.armed(of: diagram)
    session.handleArmed(.moved(to: point), on: scene, of: diagram)

    session.handleArmed(
      .pressed(point: point, slop: CanvasSession.slop, extending: false),
      on: scene,
      of: diagram,
    )

    #expect(!session.isLinkArmed)
    #expect(!session.isLinking)
    #expect(!session.isAwaitingSave)
    #expect(session.armedLink == nil)
    #expect(session.edits(on: diagram).isEmpty)
    #expect(try session.selection == [Sample.identifier("a")])
  }

  @Test
  func `disarming ends it with nothing saved and the source still selected`() throws {
    let diagram = try LinkSample.boxes()
    let scene = DragSample.scene(of: diagram)
    var session = try Self.armed(of: diagram)
    session.handleArmed(.moved(to: Self.overB), on: scene, of: diagram)

    session.disarmLink()

    #expect(!session.isLinkArmed)
    #expect(!session.isLinking)
    #expect(session.armedLink == nil)
    #expect(session.edits(on: diagram).isEmpty)
    #expect(try session.selection == [Sample.identifier("a")])
  }

  /// Where a press that ends an armed arrow lands: on empty canvas, on the source's handle, or
  /// on the source's middle.
  enum Ending: CaseIterable, CustomTestStringConvertible {
    case emptyCanvas
    case handle
    case source

    var point: Point {
      switch self {
      case .emptyCanvas: Point(x: 420, y: 300)
      case .handle: Point(x: 300, y: 200)
      case .source: Point(x: 200, y: 150)
      }
    }

    var testDescription: String {
      switch self {
      case .emptyCanvas: "on empty canvas"
      case .handle: "on a handle"
      case .source: "on the source"
      }
    }
  }

  @Test(arguments: Ending.allCases)
  func `the press that ends it starts no drag, resize or selection box`(ending: Ending) throws {
    let diagram = try LinkSample.boxes()
    let scene = DragSample.scene(of: diagram)
    var session = try Self.armed(of: diagram)
    let point = ending.point

    session.handleArmed(
      .pressed(point: point, slop: CanvasSession.slop, extending: false),
      on: scene,
      of: diagram,
    )
    let away = DragSample.point(point, movedBy: 60, 70)
    session.handle(.moved(to: away), on: scene, of: diagram)
    session.handle(.released(point: away), on: scene, of: diagram)

    #expect(!session.isDragging)
    #expect(!session.isResizing)
    #expect(session.selectionBox == nil)
    #expect(session.edits(on: diagram).isEmpty)
    #expect(try session.selection == [Sample.identifier("a")])
  }

  @Test
  func `a release or a double-click while armed changes nothing`() throws {
    let diagram = try LinkSample.boxes()
    let scene = DragSample.scene(of: diagram)
    var session = try Self.armed(of: diagram)
    session.handleArmed(.moved(to: Self.overB), on: scene, of: diagram)
    let before = session

    session.handleArmed(.released(point: Self.overB), on: scene, of: diagram)
    session.handleArmed(.doubleClicked(point: Self.overB, slop: 3), on: scene, of: diagram)

    #expect(session == before)
  }

  /// What is selected when an arrow is asked to be armed: nothing, two boxes, or a note.
  enum Selection: CaseIterable, CustomTestStringConvertible {
    case nothing
    case twoBoxes
    case note

    var names: [String] {
      switch self {
      case .nothing: []
      case .twoBoxes: ["a", "b"]
      case .note: ["note-1"]
      }
    }

    var testDescription: String {
      switch self {
      case .nothing: "nothing"
      case .twoBoxes: "two boxes"
      case .note: "a note"
      }
    }
  }

  @Test(arguments: Selection.allCases)
  func `nothing is armed unless exactly one shape is selected`(selection: Selection) throws {
    let diagram = try LinkSample.boxes(notes: [Sample.note("note-1", at: Point(x: 740, y: 300))])
    let scene = DragSample.scene(of: diagram)
    var session = try LinkSample.session()
    try session.select(Sample.identifiers(selection.names))

    session.armLink(slop: CanvasSession.slop, on: scene)

    #expect(!session.isLinkArmed)
    #expect(!session.isLinking)
  }

  @Test
  func `nothing is armed while a press or a text edit is under way`() throws {
    let diagram = try LinkSample.boxes()
    let scene = DragSample.scene(of: diagram)
    var pressing = try LinkSample.session()
    let middle = try DragSample.middle(of: "a", in: scene)
    pressing.handle(
      .pressed(point: middle, slop: CanvasSession.slop, extending: false),
      on: scene,
      of: diagram,
    )
    var editing = try LinkSample.session()
    try editing.beginTextEdit(of: Sample.identifier("a"), on: scene, of: diagram)
    try #require(editing.textEdit != nil)

    pressing.armLink(slop: CanvasSession.slop, on: scene)
    editing.armLink(slop: CanvasSession.slop, on: scene)

    #expect(!pressing.isLinkArmed)
    #expect(!editing.isLinkArmed)
    #expect(!editing.isLinking)
  }

  @Test
  func `the source gone in an outside change ends the armed arrow`() throws {
    let diagram = try LinkSample.boxes()
    var session = try Self.armed(of: diagram)

    try session.follow(diagram.applying([.remove(Sample.identifier("a"))]))

    #expect(!session.isLinkArmed)
    #expect(!session.isLinking)
  }

  @Test
  func `a press on the dot with nothing armed still starts the usual link`() throws {
    let diagram = try LinkSample.boxes()
    var session = try LinkSample.session()

    try session.link(from: "a", through: [Self.overB], of: diagram)

    #expect(!session.isLinkArmed)
    #expect(session.armedLink == nil)
    #expect(try session.link?.target == Sample.identifier("b"))
  }
}
