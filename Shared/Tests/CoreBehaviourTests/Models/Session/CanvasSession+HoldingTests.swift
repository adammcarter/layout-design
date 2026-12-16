import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct CanvasSessionHoldingTests {
  /// A drag of one shape or note of `DragSample.noted` over the middles of other items, and
  /// the notes that must not move on the way.
  struct Run: CustomTestStringConvertible {
    let placed: Bool
    let pressed: String
    let over: [String]
    let still: [String]

    var testDescription: String {
      "\(pressed) over \(over.joined(separator: " and ")), \(placed ? "placed" : "arranged")"
    }
  }

  /// Drags the run's item step by step, checking at every step, and after the drop, that each
  /// note that must stay still keeps the card it had at the press.
  private static func check(_ run: Run) throws {
    let diagram = try DragSample.noted(placed: run.placed)
    let scene = DragSample.scene(of: diagram)
    let before = DragSample.cards(in: scene)
    let start = try DragSample.spot(of: run.pressed, in: scene)
    let steps = try DragSample.steps(from: start, over: run.over, in: scene)
    var session = DragSample.pressed(at: start, of: diagram)

    for step in steps {
      session.handle(.moved(to: step), on: scene, of: diagram)
      let shown = DragSample.cards(in: DragSample.scene(of: session.shown(diagram)))
      for name in run.still {
        let was = try #require(before[name])
        #expect(shown[name] == was, "\(name) moved at \(step)")
      }
    }
    session.handle(.released(point: steps.last ?? start), on: scene, of: diagram)

    try #require(session.isAwaitingSave)
    let stored = try diagram.applying(session.edits(on: diagram))
    let after = DragSample.cards(in: DragSample.scene(of: stored))
    for name in run.still {
      let was = try #require(before[name])
      #expect(after[name] == was, "\(name) moved at the drop")
    }
  }

  @Test(
    arguments: [
      Run(placed: true, pressed: "c", over: ["note-1", "a"], still: ["note-1", "note-2", "note-3"]),
      Run(placed: true, pressed: "b", over: ["note-1", "a"], still: ["note-1", "note-2"]),
      Run(
        placed: false,
        pressed: "c",
        over: ["note-1", "a", "note-2"],
        still: ["note-1", "note-2", "note-3"],
      ),
      Run(placed: false, pressed: "b", over: ["note-1", "a"], still: ["note-1", "note-2"]),
    ],
  )
  func `while a box is dragged, every note that does not travel keeps its card`(run: Run) throws {
    try Self.check(run)
  }

  @Test(
    arguments: [
      Run(placed: true, pressed: "note-3", over: ["note-1", "note-2"], still: ["note-1", "note-2"]),
      Run(placed: false, pressed: "note-2", over: ["note-1", "a"], still: ["note-1", "note-3"]),
      Run(
        placed: false,
        pressed: "note-3",
        over: ["note-1", "note-2"],
        still: ["note-1", "note-2"],
      ),
    ],
  )
  func `while a note is dragged, every other note keeps its card`(run: Run) throws {
    try Self.check(run)
  }

  /// Whether the shape gets a place of its own: it is not a frame that wraps what it holds.
  private static func isPlaceable(
    _ shape: DiagramShape,
    in diagram: Diagram,
  ) -> Bool {
    shape.form != .frame || shape.size != nil
      || !diagram.shapes.contains { $0.container == shape.id }
  }

  /// A diagram for a drag of notes alone: `DragSample.noted`, placed or not, or
  /// `DragSample.arranged`, with frames that wrap what they hold, in either flow.
  struct NotesOnly: CustomTestStringConvertible {
    let placed: Bool
    let arranged: FlowDirection?

    var testDescription: String {
      guard let arranged else {
        return placed ? "noted, placed" : "noted, arranged"
      }

      return "arranged \(arranged)"
    }

    func diagram() throws -> Diagram {
      try arranged.map(DragSample.arranged) ?? DragSample.noted(placed: placed)
    }
  }

  @Test(
    arguments: [
      NotesOnly(placed: false, arranged: nil),
      NotesOnly(placed: true, arranged: nil),
      NotesOnly(placed: false, arranged: .down),
      NotesOnly(placed: false, arranged: .right),
    ],
  )
  func `a drag of notes alone saves every place and changes no shape's frame`(
    notesOnly: NotesOnly,
  ) throws {
    let diagram = try notesOnly.diagram()
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.card(of: "note-1", in: scene).center
    let end = DragSample.point(start, movedBy: 120, 90)
    var session = DragSample.pressed(at: start, of: diagram)

    session.handle(.moved(to: end), on: scene, of: diagram)
    let shownDuring = session.shown(diagram)
    session.handle(.released(point: end), on: scene, of: diagram)
    let edits = session.edits(on: diagram)

    try #require(session.isAwaitingSave)
    let stored = try diagram.applying(edits)
    #expect(DragSample.scene(of: shownDuring).shapes == scene.shapes)
    #expect(DragSample.scene(of: stored).shapes == scene.shapes)
    #expect(stored.notes.allSatisfy { $0.position != nil })
    #expect(stored.shapes.allSatisfy { shape in
      shape.position != nil || !Self.isPlaceable(shape, in: stored)
    })
    for shape in diagram.shapes
      where shape.position == nil && Self.isPlaceable(shape, in: diagram)
    {
      let place = try DragSample.place(of: shape.id.rawValue, in: edits)
      #expect(try place == DiagramPosition(
        point: DragSample.frame(of: shape.id.rawValue, in: scene).origin,
        isPlacedByPerson: false,
      ))
    }
  }

  @Test(arguments: [false, true])
  func `a drag of a box saves a place for every shape and every note`(placed: Bool) throws {
    let diagram = try DragSample.noted(placed: placed)
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.middle(of: "c", in: scene)
    let end = DragSample.point(start, movedBy: -30, 70)
    var session = DragSample.pressed(at: start, of: diagram)

    session.handle(.moved(to: end), on: scene, of: diagram)
    session.handle(.released(point: end), on: scene, of: diagram)

    try #require(session.isAwaitingSave)
    let stored = try diagram.applying(session.edits(on: diagram))
    #expect(stored.shapes.allSatisfy { $0.position != nil })
    #expect(stored.notes.allSatisfy { $0.position != nil })
    #expect(DragSample.cards(in: DragSample.scene(of: stored)) == DragSample.cards(in: scene))
  }

  /// A diagram nobody has dragged, and the item a click lands on, or none.
  struct Click: CustomTestStringConvertible {
    let arranged: Bool
    let item: String?

    var testDescription: String {
      "\(item ?? "empty canvas") in \(arranged ? "arranged" : "noted")"
    }
  }

  @Test(
    arguments: [
      Click(arranged: false, item: "a"),
      Click(arranged: false, item: "note-1"),
      Click(arranged: false, item: nil),
      Click(arranged: true, item: "c"),
      Click(arranged: true, item: "note-1"),
    ],
  )
  func `opening and clicking a diagram nobody has dragged saves nothing`(click: Click) throws {
    let diagram = try click.arranged ? DragSample.arranged() : DragSample.noted(placed: false)
    let scene = DragSample.scene(of: diagram)
    let point = try click.item.map { name in
      try DragSample.spot(of: name, in: scene)
    } ?? Point(x: -500, y: -500)
    var session = CanvasSession()

    session.click(at: point, on: scene, of: diagram)

    #expect(session.edits(on: diagram).isEmpty)
    #expect(!session.isAwaitingSave)
    #expect(session.shown(diagram) == diagram)
    #expect(DragSample.scene(of: session.shown(diagram)) == scene)
  }

  /// A press on an item of a diagram nobody has placed, let go where it began, after going
  /// away or not.
  struct StillDrop: CustomTestStringConvertible {
    let arranged: Bool
    let pressed: String
    let wentAway: Bool

    var testDescription: String {
      "\(pressed) in \(arranged ? "arranged" : "noted")\(wentAway ? ", away and back" : "")"
    }
  }

  @Test(
    arguments: [
      StillDrop(arranged: false, pressed: "a", wentAway: false),
      StillDrop(arranged: false, pressed: "a", wentAway: true),
      StillDrop(arranged: false, pressed: "note-1", wentAway: false),
      StillDrop(arranged: false, pressed: "note-1", wentAway: true),
      StillDrop(arranged: true, pressed: "c", wentAway: true),
    ],
  )
  func `a drop with no travel saves nothing, not even a held place`(drop: StillDrop) throws {
    let diagram = try drop.arranged ? DragSample.arranged() : DragSample.noted(placed: false)
    let start = try DragSample.spot(of: drop.pressed, in: DragSample.scene(of: diagram))
    var session = CanvasSession()

    session.drop(
      from: start,
      through: drop.wentAway ? [DragSample.point(start, movedBy: 80, 40), start] : [start],
      of: diagram,
    )

    #expect(session.edits(on: diagram).isEmpty)
    #expect(!session.isAwaitingSave)
    #expect(session.shown(diagram) == diagram)
  }

  @Test(arguments: ["note-1", "note-2", "a"])
  func `a held note or box removed during the drag leaves it, and the drag goes on`(
    removed: String,
  ) throws {
    let diagram = try DragSample.noted(placed: false)
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.middle(of: "c", in: scene)
    let origin = try DragSample.frame(of: "c", in: scene).origin
    var session = DragSample.pressed(at: start, of: diagram)
    session.handle(.moved(to: DragSample.point(start, movedBy: 30, 0)), on: scene, of: diagram)
    let without = try diagram.applying([.remove(Sample.identifier(removed))])

    session.follow(without)
    session.handle(.moved(to: DragSample.point(start, movedBy: 50, 20)), on: scene, of: without)

    let edits = session.edits(on: without)
    #expect(DragSample.places(of: removed, in: edits).isEmpty)
    #expect(
      try DragSample.place(of: "c", in: edits)
        == DiagramPosition(
          point: DragSample.point(origin, movedBy: 50, 20),
          isPlacedByPerson: true,
        ),
    )
    let shown = try without.applying(edits)
    #expect(session.shown(without) == shown)
    #expect(shown.notes.allSatisfy { $0.position != nil })
    let before = DragSample.cards(in: scene)
    for (name, card) in DragSample.cards(in: DragSample.scene(of: shown)) {
      #expect(card == before[name], "\(name) moved")
    }
  }
}
