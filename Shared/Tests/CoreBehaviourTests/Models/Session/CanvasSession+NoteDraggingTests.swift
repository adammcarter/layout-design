import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct CanvasSessionNoteDraggingTests {
  /// The edit that moves the named note's card by the travel from where it is in the scene.
  private static func moveNote(
    _ name: String,
    in scene: DiagramScene,
    by travel: Point,
  ) throws -> DiagramEdit {
    let origin = try DragSample.card(of: name, in: scene).origin
    return try DragSample.move(name, to: DragSample.point(origin, movedBy: travel.x, travel.y))
  }

  /// The edit that moves the named shape by the travel from where it is in the scene.
  private static func moveShape(
    _ name: String,
    in scene: DiagramScene,
    by travel: Point,
  ) throws -> DiagramEdit {
    let origin = try DragSample.frame(of: name, in: scene).origin
    return try DragSample.move(name, to: DragSample.point(origin, movedBy: travel.x, travel.y))
  }

  /// The identifiers the edits move, in order.
  private static func moved(by edits: [DiagramEdit]) -> [String] {
    edits.compactMap { edit in
      guard case let .move(identifier, _) = edit else {
        return nil
      }

      return identifier.rawValue
    }
  }

  /// A session with the named items selected, by a click on the first and Shift-clicks on
  /// the rest, each in the middle of its card or its frame.
  private static func session(
    selecting names: [String],
    of diagram: Diagram,
  ) throws -> CanvasSession {
    let scene = DragSample.scene(of: diagram)
    var session = CanvasSession()
    for (index, name) in names.enumerated() {
      let isNote = scene.notes.contains { $0.id.rawValue == name }
      let middle = isNote
        ? try DragSample.card(of: name, in: scene).center
        : try DragSample.middle(of: name, in: scene)
      session.click(at: middle, extending: index > 0, on: scene, of: diagram)
    }
    let selected = try Sample.identifiers(names)
    try #require(session.selection == selected)
    return session
  }

  @Test(arguments: [Point(x: 0, y: 0), Point(x: 2, y: -2)])
  func `a press on a note that stays within the slop moves nothing`(wander: Point) throws {
    let diagram = try DragSample.noted()
    let start = try DragSample.card(of: "note-1", in: DragSample.scene(of: diagram)).center
    var session = CanvasSession()

    session.drop(
      from: start,
      through: [DragSample.point(start, movedBy: wander.x, wander.y)],
      of: diagram,
    )

    #expect(try session.selection == Sample.identifiers(["note-1"]))
    #expect(session.edits(on: diagram).isEmpty)
    #expect(!session.isAwaitingSave)
  }

  @Test(arguments: [false, true])
  func `past the slop a dragged note sits under the pointer by the full travel, even over a box`(
    ontoBox: Bool,
  ) throws {
    let diagram = try DragSample.noted()
    let scene = DragSample.scene(of: diagram)
    let card = try DragSample.card(of: "note-1", in: scene)
    let middleOfB = try DragSample.middle(of: "b", in: scene)
    let travel = ontoBox
      ? Point(x: middleOfB.x - card.center.x, y: middleOfB.y - card.center.y)
      : Point(x: 3.5, y: 0)
    var session = CanvasSession()

    session.drag(
      from: card.center,
      through: [DragSample.point(card.center, movedBy: travel.x, travel.y)],
      of: diagram,
    )

    #expect(
      try DragSample.byPerson(session.edits(on: diagram))
        == [Self.moveNote("note-1", in: scene, by: travel)],
    )
    let shown = DragSample.scene(of: session.shown(diagram))
    #expect(
      try DragSample.card(of: "note-1", in: shown).origin
        == DragSample.point(card.origin, movedBy: travel.x, travel.y),
    )
  }

  @Test
  func `a drag on a note that is not selected selects it and moves only it`() throws {
    let diagram = try DragSample.noted()
    let scene = DragSample.scene(of: diagram)
    var session = try Self.session(selecting: ["b", "note-1"], of: diagram)
    let start = try DragSample.card(of: "note-2", in: scene).center

    session.drag(from: start, through: [DragSample.point(start, movedBy: 30, 10)], of: diagram)

    #expect(try session.selection == Sample.identifiers(["note-2"]))
    #expect(
      try DragSample.byPerson(session.edits(on: diagram))
        == [Self.moveNote("note-2", in: scene, by: Point(x: 30, y: 10))],
    )
  }

  @Test(arguments: ["a", "note-1", "note-3"])
  func `a drag on a selected item moves the whole selection, boxes and notes, each once`(
    pressed: String,
  ) throws {
    let diagram = try DragSample.noted()
    let scene = DragSample.scene(of: diagram)
    var session = try Self.session(selecting: ["note-1", "a", "note-3"], of: diagram)
    let start = pressed == "a"
      ? try DragSample.middle(of: "a", in: scene)
      : try DragSample.card(of: pressed, in: scene).center
    // Far past everything on both axes, so `a` clicks into line with nothing.
    let travel = Point(x: -1500, y: 1500)

    session.drag(
      from: start,
      through: [DragSample.point(start, movedBy: travel.x, travel.y)],
      of: diagram,
    )

    #expect(
      try DragSample.byPerson(session.edits(on: diagram)) == [
        Self.moveShape("a", in: scene, by: travel),
        Self.moveNote("note-1", in: scene, by: travel),
        Self.moveNote("note-3", in: scene, by: travel),
      ],
    )
  }

  @Test(arguments: [false, true], [["note-1"], ["note-1", "note-2"]])
  func `a drag of only notes changes no shape, during the drag and after the drop`(
    placed: Bool,
    notes: [String],
  ) throws {
    let diagram = try DragSample.noted(placed: placed)
    let scene = DragSample.scene(of: diagram)
    var session = try Self.session(selecting: notes, of: diagram)
    let start = try DragSample.card(of: "note-1", in: scene).center
    let end = DragSample.point(start, movedBy: 120, 90)

    session.drag(from: start, through: [end], of: diagram)
    let during = session.edits(on: diagram)
    let shownDuring = session.shown(diagram)
    session.handle(.released(point: end), on: scene, of: diagram)
    let after = session.edits(on: diagram)
    let shownAfter = session.shown(diagram)

    #expect(session.isAwaitingSave)
    #expect(Self.moved(by: DragSample.byPerson(during)) == notes)
    #expect(Self.moved(by: DragSample.byPerson(after)) == notes)
    if placed {
      #expect(shownDuring.shapes == diagram.shapes)
      #expect(shownAfter.shapes == diagram.shapes)
    }
    #expect(DragSample.scene(of: shownDuring).shapes == scene.shapes)
    #expect(DragSample.scene(of: shownAfter).shapes == scene.shapes)
  }

  /// A note, the box it is pinned to, and a travel that takes its card well clear of the box.
  struct PinnedNote: CustomTestStringConvertible {
    let note: String
    let box: String
    let travel: Point

    var testDescription: String {
      "\(note) on \(box)"
    }
  }

  @Test(
    arguments: [
      PinnedNote(note: "note-1", box: "a", travel: Point(x: -400, y: -200)),
      PinnedNote(note: "note-3", box: "b", travel: Point(x: 200, y: 150)),
    ],
  )
  func `a moved note's pin still ends on its box`(pinned: PinnedNote) throws {
    let diagram = try DragSample.noted()
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.card(of: pinned.note, in: scene).center
    let end = DragSample.point(start, movedBy: pinned.travel.x, pinned.travel.y)
    var session = CanvasSession()

    session.drag(from: start, through: [end], of: diagram)

    let shown = DragSample.scene(of: session.shown(diagram))
    let pin = try #require(DragSample.note(pinned.note, in: shown).pin)
    let box = try DragSample.frame(of: pinned.box, in: shown)
    #expect(DragSample.isOnEdge(pin.end, of: box), "\(pin.end) is not on \(box)")
    #expect(try DragSample.isOnEdge(pin.start, of: DragSample.card(of: pinned.note, in: shown)))
    #expect(try pin != #require(DragSample.note(pinned.note, in: scene).pin))
  }

  @Test
  func `a moved note on a connector still points at the connector's label`() throws {
    let diagram = try DragSample.noted()
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.card(of: "note-2", in: scene).center
    var session = CanvasSession()

    session.drag(from: start, through: [DragSample.point(start, movedBy: 60, -220)], of: diagram)

    let shown = DragSample.scene(of: session.shown(diagram))
    let pin = try #require(DragSample.note("note-2", in: shown).pin)
    let label = try #require(shown.connectors.first?.label?.frame)
    #expect(DragSample.isOnEdge(pin.end, of: label), "\(pin.end) is not on \(label)")
    #expect(try pin != #require(DragSample.note("note-2", in: scene).pin))
  }

  @Test
  func `dragging a box takes its placed note along, its pin still on the box`() throws {
    let diagram = try DragSample.noted()
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.middle(of: "b", in: scene)
    var session = CanvasSession()

    session.drag(from: start, through: [DragSample.point(start, movedBy: 60, 40)], of: diagram)

    let shown = DragSample.scene(of: session.shown(diagram))
    #expect(Self.moved(by: DragSample.byPerson(session.edits(on: diagram))) == ["b", "note-3"])
    #expect(try DragSample.card(of: "note-3", in: shown).origin == DragSample.point(
      DragSample.card(of: "note-3", in: scene).origin,
      movedBy: 60,
      40,
    ))
    let pin = try #require(DragSample.note("note-3", in: shown).pin)
    let box = try DragSample.frame(of: "b", in: shown)
    #expect(DragSample.isOnEdge(pin.end, of: box), "\(pin.end) is not on \(box)")
    #expect(try pin != #require(DragSample.note("note-3", in: scene).pin))
  }

  @Test
  func `the pressed note removed during the drag ends it, and the rest of the gesture does nothing`(
  ) throws {
    let diagram = try DragSample.noted()
    let scene = DragSample.scene(of: diagram)
    var session = try Self.session(selecting: ["note-1", "note-3"], of: diagram)
    let start = try DragSample.card(of: "note-1", in: scene).center
    session.drag(from: start, through: [DragSample.point(start, movedBy: 30, 0)], of: diagram)
    let without = try diagram.applying([.remove(Sample.identifier("note-1"))])

    session.follow(without)
    session.handle(.moved(to: DragSample.point(start, movedBy: 60, 0)), on: scene, of: without)
    session.handle(
      .released(point: DragSample.point(start, movedBy: 60, 0)),
      on: scene,
      of: without,
    )

    #expect(session.edits(on: without).isEmpty)
    #expect(!session.isAwaitingSave)
    #expect(session.shown(without) == without)
    #expect(try session.selection == Sample.identifiers(["note-3"]))
  }

  @Test
  func `another dragged note removed during the drag leaves it, and the drag goes on`() throws {
    let diagram = try DragSample.noted()
    let scene = DragSample.scene(of: diagram)
    var session = try Self.session(selecting: ["note-1", "note-3"], of: diagram)
    let start = try DragSample.card(of: "note-1", in: scene).center
    session.drag(from: start, through: [DragSample.point(start, movedBy: 30, 0)], of: diagram)
    let without = try diagram.applying([.remove(Sample.identifier("note-3"))])

    session.follow(without)
    session.handle(.moved(to: DragSample.point(start, movedBy: 50, 0)), on: scene, of: without)

    #expect(
      try DragSample.byPerson(session.edits(on: without)) == [Self.moveNote(
        "note-1",
        in: scene,
        by: Point(x: 50, y: 0),
      )],
    )
    #expect(try session.selection == Sample.identifiers(["note-1"]))
  }

  @Test(arguments: [false, true])
  func `a frame dragged with what it holds takes a note on a shape it holds along, selected or not`(
    isNoteSelected: Bool,
  ) throws {
    let diagram = try DragSample.nested().applying([
      .addNote(Sample.note("n", pinnedTo: "x", at: Point(x: 100, y: 600))),
    ])
    let scene = DragSample.scene(of: diagram)
    let outer = try DragSample.frame(of: "outer", in: scene)
    let start = Point(x: outer.minX + 4, y: outer.maxY - 4)
    var session = CanvasSession()
    session.click(at: start, on: scene, of: diagram)
    if isNoteSelected {
      try session.click(
        at: DragSample.card(of: "n", in: scene).center,
        extending: true,
        on: scene,
        of: diagram,
      )
    }

    session.drag(from: start, through: [DragSample.point(start, movedBy: -70, 30)], of: diagram)

    let travel = Point(x: -70, y: 30)
    let expected = try [
      Self.moveShape("x", in: scene, by: travel),
      Self.moveShape("y", in: scene, by: travel),
      Self.moveNote("n", in: scene, by: travel),
    ]
    #expect(session.edits(on: diagram) == expected)
  }
}
