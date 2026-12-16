import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Tidy Up: with nothing selected the whole diagram is laid out again as if nothing had a place;
/// with shapes selected only they are, among themselves, where the selection was, and their
/// notes find room again; nothing else moves.
struct CanvasSessionTidyingTests {
  /// A selection on a diagram, and the shapes it tidies.
  struct Case: Sendable, CustomTestStringConvertible {
    let direction: FlowDirection
    let isPlaced: Bool
    let selected: [String]
    let tidied: [String]

    var testDescription: String {
      let names = selected.joined(separator: ", ")
      return "\(names) flowing \(direction), \(isPlaced ? "placed" : "never dragged")"
    }

    /// `TidySample.scattered` when placed, else `DragSample.arranged`, flowing the case's way.
    func diagram() throws -> Diagram {
      try isPlaced ? TidySample.scattered(direction) : DragSample.arranged(direction)
    }
  }

  nonisolated static let selections = [
    Case(direction: .down, isPlaced: true, selected: ["a", "b", "c"], tidied: ["a", "b", "c"]),
    Case(
      direction: .down,
      isPlaced: true,
      selected: ["inner", "e"],
      tidied: ["inner", "a", "b", "e"],
    ),
    Case(
      direction: .right,
      isPlaced: true,
      selected: ["outer", "a"],
      tidied: ["outer", "inner", "a", "b", "d"],
    ),
    Case(direction: .right, isPlaced: true, selected: ["c", "e", "d"], tidied: ["c", "e", "d"]),
    Case(direction: .down, isPlaced: false, selected: ["c", "e"], tidied: ["c", "e"]),
  ]

  @Test(arguments: [FlowDirection.down, .right])
  func `with nothing selected the diagram is laid out as if nothing had a place, sizes kept`(
    direction: FlowDirection,
  ) throws {
    let diagram = try TidySample.scattered(direction)
    let unplaced = try TidySample.unplaced(diagram)

    let (edits, after) = try TidySample.tidy(selecting: [], in: diagram)

    try #require(!edits.isEmpty)
    #expect(DragSample.scene(of: after) == DragSample.scene(of: unplaced))
    #expect(DragSample.scene(of: after) != DragSample.scene(of: diagram))
    #expect(after.shapes.allSatisfy { $0.position == nil })
    #expect(after.notes.allSatisfy { $0.position == nil })
    #expect(after.shapes.first { $0.id.rawValue == "a" }?.size == Size(width: 160, height: 90))
    #expect(edits.allSatisfy { edit in
      if case .move(_, to: nil) = edit {
        return true
      }
      return false
    })
  }

  @Test
  func `with nothing selected and nothing placed there is nothing to tidy`() throws {
    let (edits, _) = try TidySample.tidy(selecting: [], in: DragSample.arranged())

    #expect(edits.isEmpty)
  }

  @Test(arguments: [[String](), ["c", "e"]])
  func `nothing is tidied while a press is under way`(selected: [String]) throws {
    let diagram = try TidySample.scattered()
    let scene = DragSample.scene(of: diagram)
    var session = try DragSample.pressed(at: DragSample.middle(of: "c", in: scene), of: diagram)
    try session.select(Set(selected.map(Sample.identifier)))
    try #require(!session.isAtRest)

    #expect(session.tidying(on: scene, of: diagram, measurer: FixedWidthMeasurer()).isEmpty)
  }

  @Test(arguments: selections)
  func `the tidied shapes sit among themselves as the layout of only them`(
    selection: Case,
  ) throws {
    let diagram = try selection.diagram()
    let alone = try Sample.frames(
      in: DragSample.scene(of: TidySample.only(selection.tidied, of: diagram)),
    )

    let (edits, after) = try TidySample.tidy(selecting: selection.selected, in: diagram)

    try #require(!edits.isEmpty)
    let frames = Sample.frames(in: DragSample.scene(of: after))
    let placed = try TidySample.fromCorner(of: selection.tidied, in: frames)
    let expected = try TidySample.fromCorner(of: selection.tidied, in: alone)
    for name in selection.tidied {
      #expect(TidySample.isClose(placed[name], expected[name]), "\(name)")
    }
  }

  @Test(arguments: selections)
  func `no shape that is not tidied moves, nor a note on one`(selection: Case) throws {
    let diagram = try selection.diagram()
    let before = ArrangeSample.places(in: diagram)
    let tidied = Set(selection.tidied)
    let wrapping: Set = ["inner", "outer"]
    let onTidied = diagram.notes.filter { note in
      guard let item = note.pinnedTo else {
        return false
      }

      let ends = diagram.connectors.first { $0.id == item }.map { [$0.from, $0.to] } ?? [item]
      return ends.allSatisfy { end in
        tidied.contains(end.rawValue)
      }
    }.map(\.id.rawValue)

    let (edits, after) = try TidySample.tidy(selecting: selection.selected, in: diagram)

    try #require(!edits.isEmpty)
    let places = ArrangeSample.places(in: after)
    let still = before.keys.filter { name in
      !tidied.contains(name) && !wrapping.contains(name) && !onTidied.contains(name)
    }
    try #require(still.count >= 3)
    for name in still {
      #expect(places[name] == before[name], "\(name)")
    }
  }

  @Test
  func `a selected group is laid out with what it holds, as the layout lays that group out`(
  ) throws {
    let diagram = try TidySample.scattered()
    let tidied = ["inner", "a", "b"]
    let alone = try Sample.frames(in: DragSample.scene(of: TidySample.only(tidied, of: diagram)))

    let (_, after) = try TidySample.tidy(selecting: ["inner"], in: diagram)

    let placed = try TidySample.fromCorner(
      of: tidied,
      in: Sample.frames(in: DragSample.scene(of: after)),
    )
    let expected = try TidySample.fromCorner(of: tidied, in: alone)
    for name in tidied {
      #expect(TidySample.isClose(placed[name], expected[name]), "\(name)")
    }
    #expect(after.shapes.first { $0.id.rawValue == "a" }?.container?.rawValue == "inner")
    #expect(after.shapes.first { $0.id.rawValue == "inner" }?.container?.rawValue == "outer")
  }

  @Test
  func `a child of a group that is not selected stays in it, and the group wraps it again`(
  ) throws {
    let diagram = try TidySample.scattered()
    let before = Sample.frames(in: DragSample.scene(of: diagram))

    let (edits, after) = try TidySample.tidy(selecting: ["a", "b"], in: diagram)

    try #require(!edits.isEmpty)
    let frames = Sample.frames(in: DragSample.scene(of: after))
    let inner = try #require(frames["inner"])
    let outer = try #require(frames["outer"])
    for name in ["a", "b"] {
      #expect(after.shapes.first { $0.id.rawValue == name }?.container?.rawValue == "inner")
      let frame = try #require(frames[name])
      #expect(inner.union(frame) == inner, "\(name)")
    }
    #expect(outer.union(inner) == outer)
    #expect(inner != before["inner"])
  }

  /// A selection on a sample whose notes on tidied items find room, and the notes that do not.
  struct NoteCase: Sendable, CustomTestStringConvertible {
    let sample: String
    let selected: [String]
    let finding: [String]
    let still: [String]

    var testDescription: String {
      "\(selected.joined(separator: ", ")) in \(sample)"
    }

    /// `DragSample.noted()`, or `ArrangeSample.boxes()`.
    func diagram() throws -> Diagram {
      try sample == "noted" ? DragSample.noted() : ArrangeSample.boxes()
    }
  }

  nonisolated static let noteCases = [
    NoteCase(
      sample: "noted",
      selected: ["a", "b"],
      finding: ["note-1", "note-2", "note-3"],
      still: [],
    ),
    NoteCase(sample: "noted", selected: ["b"], finding: ["note-3"], still: ["note-1", "note-2"]),
    NoteCase(
      sample: "boxes",
      selected: ["p", "q", "note-3"],
      finding: ["note-1", "note-2"],
      still: ["note-3"],
    ),
    NoteCase(
      sample: "boxes",
      selected: ["q", "r"],
      finding: ["note-2"],
      still: ["note-1", "note-3"],
    ),
  ]

  @Test(arguments: noteCases)
  func `notes on tidied items find room beside their new places, saved as not a person's`(
    noteCase: NoteCase,
  ) throws {
    let diagram = try noteCase.diagram()
    let before = DragSample.cards(in: DragSample.scene(of: diagram))

    let (edits, after) = try TidySample.tidy(selecting: noteCase.selected, in: diagram)

    try #require(!edits.isEmpty)
    let cards = DragSample.cards(in: DragSample.scene(of: after))
    let found = try DragSample.cards(
      in: DragSample.scene(of: TidySample.unplacing(noteCase.finding, in: after)),
    )
    for name in noteCase.finding {
      #expect(cards[name] == found[name], "\(name)")
      let note = after.notes.first { $0.id.rawValue == name }
      #expect(note?.position?.isPlacedByPerson == false, "\(name)")
    }
    for name in noteCase.still {
      #expect(cards[name] == before[name], "\(name)")
    }
  }

  @Test
  func `one tidied box stays where it is, and only its notes find room again`() throws {
    let diagram = try DragSample.noted()
    let before = Sample.frames(in: DragSample.scene(of: diagram))
    let card = try DragSample.card(of: "note-3", in: DragSample.scene(of: diagram))

    let (edits, after) = try TidySample.tidy(selecting: ["b"], in: diagram)

    try #require(!edits.isEmpty)
    #expect(Sample.frames(in: DragSample.scene(of: after)) == before)
    #expect(try DragSample.card(of: "note-3", in: DragSample.scene(of: after)) != card)
  }

  @Test
  func `arrows to boxes outside the selection are kept as they are`() throws {
    let diagram = try DragSample.noted()

    let (edits, after) = try TidySample.tidy(selecting: ["a", "c"], in: diagram)

    try #require(!edits.isEmpty)
    #expect(edits.allSatisfy(TidySample.isMove))
    #expect(after.connectors == diagram.connectors)
    #expect(DragSample.scene(of: after).connectors.map(\.id) == diagram.connectors.map(\.id))
  }

  @Test(arguments: selections)
  func `everything the batch places is placed by the layout, each item once`(
    selection: Case,
  ) throws {
    let diagram = try selection.diagram()

    let (edits, _) = try TidySample.tidy(selecting: selection.selected, in: diagram)

    try #require(!edits.isEmpty)
    var moved: [String] = []
    for edit in edits {
      guard case let .move(item, to: position) = edit else {
        Issue.record("\(edit) is not a move")
        continue
      }

      moved.append(item.rawValue)
      #expect(position?.isPlacedByPerson == false, "\(item)")
    }
    #expect(Set(moved).count == moved.count)
    if selection.isPlaced {
      let wrapping: Set = ["inner", "outer"]
      let shapes = Set(moved).intersection(diagram.shapes.map(\.id.rawValue))
      #expect(shapes == Set(selection.tidied).subtracting(wrapping))
    }
  }

  @Test(arguments: [["note-1"], ["a--b"], ["note-3", "c--d"]])
  func `with only notes or arrows selected there is nothing to tidy`(selected: [String]) throws {
    let (edits, _) = try TidySample.tidy(selecting: selected, in: TidySample.scattered())

    #expect(edits.isEmpty)
  }

  @Test(arguments: selections)
  func `a selection already tidied is nothing to tidy`(selection: Case) throws {
    let (edits, after) = try TidySample.tidy(
      selecting: selection.selected,
      in: selection.diagram(),
    )
    try #require(!edits.isEmpty)

    let (again, _) = try TidySample.tidy(selecting: selection.selected, in: after)

    #expect(again.isEmpty)
  }

  @Test
  func `one box with no notes is nothing to tidy`() throws {
    let (edits, _) = try TidySample.tidy(selecting: ["r"], in: ArrangeSample.boxes())

    #expect(edits.isEmpty)
  }

  @Test
  func `a selected group with a size of its own is not tidied, since the layout cannot lay it out`(
  ) throws {
    let (edits, _) = try TidySample.tidy(selecting: ["holder"], in: DragSample.nested())

    #expect(edits.isEmpty)
  }
}
