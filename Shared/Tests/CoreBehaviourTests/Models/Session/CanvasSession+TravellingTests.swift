import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct CanvasSessionTravellingTests {
  /// The pointer's steps from the start, each by an amount across and down from it: each far
  /// past everything on both axes, so nothing dragged clicks into line.
  private static let travels = [
    Point(x: 1500, y: 1200),
    Point(x: -1300, y: 1600),
    Point(x: 1700, y: -1400),
  ]

  /// The nested frames of `DragSample.nested` with a note with no place on `x` (in `inner`
  /// in `outer`), on `outer`, on `y`, on `z` (in `holder`), on `holder` and on the
  /// connector `x--w`.
  private static func nestedNotes() throws -> Diagram {
    try DragSample.nested().applying([
      .addNote(Sample.note("on-x", pinnedTo: "x")),
      .addNote(Sample.note("on-outer", pinnedTo: "outer")),
      .addNote(Sample.note("on-y", pinnedTo: "y")),
      .addNote(Sample.note("on-z", pinnedTo: "z")),
      .addNote(Sample.note("on-holder", pinnedTo: "holder")),
      .addNote(Sample.note("on-xw", pinnedTo: "x--w")),
    ])
  }

  /// Where a press grabs the named item: a frame by its bottom-left corner, inside it, and
  /// any other shape or note by its middle.
  private static func grip(
    of name: String,
    in scene: DiagramScene,
  ) throws -> Point {
    guard ["outer", "inner", "holder"].contains(name) else {
      return try DragSample.spot(of: name, in: scene)
    }

    let frame = try DragSample.frame(of: name, in: scene)

    return Point(x: frame.minX + 4, y: frame.maxY - 4)
  }

  /// Selects the named items, presses the named one, drags it through the travels and drops
  /// it; at every step and in the stored diagram, each travelling note's card is its card at
  /// the press moved by the travel, and each note that holds still keeps its card.
  private static func check(
    _ diagram: Diagram,
    pressing pressed: String,
    selecting names: [String] = [],
    travelling: [String],
    still: [String],
  ) throws {
    let scene = DragSample.scene(of: diagram)
    let before = DragSample.cards(in: scene)
    let start = try grip(of: pressed, in: scene)
    var session = try DragSample.pressed(
      at: start,
      clicking: names.map { name in
        try grip(of: name, in: scene)
      },
      of: diagram,
    )
    let selected = try Sample.identifiers(names.isEmpty ? [pressed] : names)
    try #require(session.selection == selected)
    var travel = Point.zero

    for step in travels {
      let point = DragSample.point(start, movedBy: step.x, step.y)
      travel = Point(x: point.x - start.x, y: point.y - start.y)
      session.handle(.moved(to: point), on: scene, of: diagram)
      try expect(
        DragSample.cards(in: DragSample.scene(of: session.shown(diagram))),
        moved: travel,
        from: before,
        travelling: travelling,
        still: still,
      )
    }
    session.handle(
      .released(point: DragSample.point(start, movedBy: travel.x, travel.y)),
      on: scene,
      of: diagram,
    )

    try #require(session.isAwaitingSave)
    let stored = try diagram.applying(session.edits(on: diagram))
    try expect(
      DragSample.cards(in: DragSample.scene(of: stored)),
      moved: travel,
      from: before,
      travelling: travelling,
      still: still,
    )
  }

  private static func expect(
    _ cards: [String: Rect],
    moved travel: Point,
    from before: [String: Rect],
    travelling: [String],
    still: [String],
  ) throws {
    for name in travelling {
      let was = try #require(before[name])
      let now = try #require(cards[name])
      #expect(
        now.origin == DragSample.point(was.origin, movedBy: travel.x, travel.y),
        "\(name) at \(now.origin), not \(was.origin) moved by \(travel)",
      )
      #expect(now.size == was.size)
    }
    for name in still {
      let was = try #require(before[name])
      #expect(cards[name] == was, "\(name) moved")
    }
  }

  /// A box of `DragSample.noted` dragged, and the notes it should take along.
  struct Carried: CustomTestStringConvertible {
    let placed: Bool
    let box: String
    let travelling: [String]
    let still: [String]

    var testDescription: String {
      "\(box) in \(placed ? "placed" : "arranged")"
    }
  }

  @Test(
    arguments: [
      Carried(placed: true, box: "b", travelling: ["note-3"], still: ["note-1", "note-2"]),
      Carried(placed: false, box: "b", travelling: ["note-3"], still: ["note-1", "note-2"]),
      Carried(placed: true, box: "a", travelling: ["note-1"], still: ["note-2", "note-3"]),
      Carried(placed: false, box: "a", travelling: ["note-1"], still: ["note-2", "note-3"]),
    ],
  )
  func `a note on a dragged box keeps its offset from the box all the way`(
    carried: Carried,
  ) throws {
    let diagram = try DragSample.noted(placed: carried.placed)
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.middle(of: carried.box, in: scene)
    let box = try DragSample.frame(of: carried.box, in: scene)

    try Self.check(
      diagram,
      pressing: carried.box,
      travelling: carried.travelling,
      still: carried.still,
    )

    var session = DragSample.pressed(at: start, of: diagram)
    session.handle(
      .moved(to: DragSample.point(start, movedBy: -1300, 1600)),
      on: scene,
      of: diagram,
    )
    let shown = DragSample.scene(of: session.shown(diagram))
    #expect(
      try DragSample.frame(of: carried.box, in: shown).origin
        == DragSample.point(box.origin, movedBy: -1300, 1600),
    )
  }

  /// A frame of `nestedNotes` dragged, and the notes it should take along.
  struct FrameDrag: CustomTestStringConvertible {
    let frame: String
    let travelling: [String]
    let still: [String]

    var testDescription: String {
      frame
    }
  }

  @Test(
    arguments: [
      FrameDrag(
        frame: "outer",
        travelling: ["on-x", "on-outer", "on-y"],
        still: ["on-z", "on-holder", "on-xw"],
      ),
      FrameDrag(
        frame: "inner",
        travelling: ["on-x"],
        still: ["on-outer", "on-y", "on-z", "on-holder", "on-xw"],
      ),
      FrameDrag(
        frame: "holder",
        travelling: ["on-z", "on-holder"],
        still: ["on-x", "on-outer", "on-y", "on-xw"],
      ),
    ],
  )
  func `a note on a frame, or on a shape it holds at any depth, travels with the frame`(
    drag: FrameDrag,
  ) throws {
    try Self.check(
      Self.nestedNotes(),
      pressing: drag.frame,
      travelling: drag.travelling,
      still: drag.still,
    )
  }

  /// Shapes dragged together, and whether a note on a connector between them travels.
  struct Ends: CustomTestStringConvertible {
    let nested: Bool
    let selected: [String]
    let pressed: String
    let isTravelling: Bool

    var testDescription: String {
      "\(selected.isEmpty ? [pressed] : selected) dragged"
    }
  }

  @Test(
    arguments: [
      Ends(nested: false, selected: ["a", "b"], pressed: "a", isTravelling: true),
      Ends(nested: false, selected: [], pressed: "a", isTravelling: false),
      Ends(nested: false, selected: [], pressed: "b", isTravelling: false),
      Ends(nested: true, selected: ["w", "outer"], pressed: "w", isTravelling: true),
      Ends(nested: true, selected: [], pressed: "outer", isTravelling: false),
    ],
  )
  func `a note on a connector travels only when both its ends move`(ends: Ends) throws {
    let diagram = try ends.nested ? Self.nestedNotes() : DragSample.noted(placed: false)
    let note = ends.nested ? "on-xw" : "note-2"

    try Self.check(
      diagram,
      pressing: ends.pressed,
      selecting: ends.selected,
      travelling: ends.isTravelling ? [note] : [],
      still: ends.isTravelling ? [] : [note],
    )
  }

  @Test(arguments: ["a", "b"])
  func `a note on a connector with one end moving holds still and its pin ends on it`(
    pressed: String,
  ) throws {
    let diagram = try DragSample.noted(placed: false)
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.middle(of: pressed, in: scene)
    var session = DragSample.pressed(at: start, of: diagram)

    session.handle(.moved(to: DragSample.point(start, movedBy: 40, 160)), on: scene, of: diagram)

    let shown = DragSample.scene(of: session.shown(diagram))
    let pin = try #require(DragSample.note("note-2", in: shown).pin)
    let label = try #require(shown.connectors.first?.label?.frame)
    #expect(try DragSample.card(of: "note-2", in: shown) == DragSample.card(
      of: "note-2",
      in: scene,
    ))
    #expect(DragSample.isOnEdge(pin.end, of: label), "\(pin.end) is not on \(label)")
  }

  @Test(arguments: [false, true], ["a", "note-1"])
  func `a selected note whose box is dragged too moves once`(
    placed: Bool,
    pressed: String,
  ) throws {
    let diagram = try DragSample.noted(placed: placed)
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.spot(of: pressed, in: scene)
    let card = try DragSample.card(of: "note-1", in: scene)
    var session = try DragSample.pressed(
      at: start,
      clicking: [DragSample.middle(of: "a", in: scene), card.center],
      of: diagram,
    )
    let selected = try Sample.identifiers(["a", "note-1"])
    try #require(session.selection == selected)

    // Far past everything on both axes, so `a` clicks into line with nothing.
    session.handle(
      .moved(to: DragSample.point(start, movedBy: 1500, -1500)),
      on: scene,
      of: diagram,
    )

    let edits = session.edits(on: diagram)
    #expect(
      try DragSample.place(of: "note-1", in: edits)
        == DiagramPosition(
          point: DragSample.point(card.origin, movedBy: 1500, -1500),
          isPlacedByPerson: true,
        ),
    )
    let shown = DragSample.scene(of: session.shown(diagram))
    #expect(try DragSample.card(of: "note-1", in: shown).origin == DragSample.point(
      card.origin,
      movedBy: 1500,
      -1500,
    ))
  }

  @Test(arguments: [false, true])
  func `a travelling note keeps whether a person placed it, and held notes are not placed by one`(
    byPerson: Bool,
  ) throws {
    let placedNote = try DragSample.noted().applying([
      .move(
        Sample.identifier("note-3"),
        to: DiagramPosition(point: Point(x: 450, y: 120), isPlacedByPerson: byPerson),
      ),
    ])
    let scene = DragSample.scene(of: placedNote)
    let start = try DragSample.middle(of: "b", in: scene)
    var session = DragSample.pressed(at: start, of: placedNote)

    session.handle(.moved(to: DragSample.point(start, movedBy: 25, 45)), on: scene, of: placedNote)

    let edits = session.edits(on: placedNote)
    #expect(try DragSample.place(of: "b", in: edits).isPlacedByPerson)
    #expect(try DragSample.place(of: "note-3", in: edits).isPlacedByPerson == byPerson)
    #expect(try !DragSample.place(of: "note-1", in: edits).isPlacedByPerson)
    #expect(try !DragSample.place(of: "note-2", in: edits).isPlacedByPerson)
  }

  @Test
  func `a travelling note with no place is saved as not placed by a person`() throws {
    let diagram = try DragSample.noted(placed: false)
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.middle(of: "a", in: scene)
    var session = DragSample.pressed(at: start, of: diagram)

    session.handle(.moved(to: DragSample.point(start, movedBy: 25, 45)), on: scene, of: diagram)

    let edits = session.edits(on: diagram)
    #expect(try DragSample.place(of: "a", in: edits).isPlacedByPerson)
    #expect(try !DragSample.place(of: "b", in: edits).isPlacedByPerson)
    #expect(try !DragSample.place(of: "note-1", in: edits).isPlacedByPerson)
    #expect(try !DragSample.place(of: "note-3", in: edits).isPlacedByPerson)
  }

  @Test
  func `a dragged note is saved as placed by a person and the others as not`() throws {
    let diagram = try DragSample.noted(placed: false)
    let scene = DragSample.scene(of: diagram)
    let start = try DragSample.card(of: "note-2", in: scene).center
    var session = DragSample.pressed(at: start, of: diagram)

    session.handle(.moved(to: DragSample.point(start, movedBy: 25, 45)), on: scene, of: diagram)

    let edits = session.edits(on: diagram)
    #expect(try DragSample.place(of: "note-2", in: edits).isPlacedByPerson)
    #expect(try !DragSample.place(of: "note-1", in: edits).isPlacedByPerson)
    #expect(try !DragSample.place(of: "note-3", in: edits).isPlacedByPerson)
  }
}
