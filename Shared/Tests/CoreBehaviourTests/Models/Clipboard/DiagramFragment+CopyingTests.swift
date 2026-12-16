import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// What Copy takes from a selection, and the places it carries.
struct DiagramFragmentCopyingTests {
  /// The fragment copied from the named items of the diagram, as the window draws it.
  static func copy(
    _ names: [String],
    of diagram: Diagram,
  ) throws -> DiagramFragment {
    let selection = try Set(names.map { name in
      try Sample.identifier(name)
    })
    return try #require(
      DiagramFragment(copying: selection, of: diagram, on: DragSample.scene(of: diagram)),
    )
  }

  /// The names of a fragment's shapes, connectors and notes, each in order.
  private struct Names {
    let shapes: [String]
    let connectors: [String]
    let notes: [String]
  }

  /// The names of the fragment's shapes, connectors and notes, each in order.
  private static func names(in fragment: DiagramFragment) -> Names {
    Names(
      shapes: fragment.diagram.shapes.map(\.id.rawValue),
      connectors: fragment.diagram.connectors.map(\.id.rawValue),
      notes: fragment.diagram.notes.map(\.id.rawValue),
    )
  }

  /// What each of the fragment's shapes and notes points at, by name.
  private static func targets(in fragment: DiagramFragment) -> [String: String] {
    var targets: [String: String] = [:]
    for shape in fragment.diagram.shapes {
      targets[shape.id.rawValue] = shape.container?.rawValue
    }
    for note in fragment.diagram.notes {
      targets[note.id.rawValue] = note.pinnedTo?.rawValue
    }
    return targets
  }

  @Test
  func `a box is copied alone, without the arrows to boxes left behind`() throws {
    let fragment = try Self.copy(["c"], of: DragSample.arranged())

    let names = Self.names(in: fragment)
    #expect(names.shapes == ["c"])
    #expect(names.connectors.isEmpty)
    #expect(names.notes.isEmpty)
  }

  @Test
  func `a group is copied with every shape it holds to any depth, with their arrow and note`(
  ) throws {
    let diagram = try DragSample.arranged()

    let fragment = try Self.copy(["outer"], of: diagram)

    let names = Self.names(in: fragment)
    #expect(names.shapes == ["outer", "inner", "a", "b", "d"])
    #expect(names.connectors == ["a--b"])
    #expect(names.notes == ["note-1"])
    #expect(
      Self.targets(in: fragment)
        == ["inner": "outer", "a": "inner", "b": "inner", "d": "outer", "note-1": "b"],
    )
  }

  @Test(arguments: [["a", "b"], ["a", "b", "a--b"]])
  func `two boxes come with the arrow between them, selected or not, and every note on them`(
    names selected: [String],
  ) throws {
    let diagram = try DragSample.noted()

    let fragment = try Self.copy(selected, of: diagram)

    let names = Self.names(in: fragment)
    #expect(names.shapes == ["a", "b"])
    #expect(names.connectors == ["a--b"])
    #expect(names.notes == ["note-1", "note-2", "note-3"])
    #expect(
      Self.targets(in: fragment) == ["note-1": "a", "note-2": "a--b", "note-3": "b"],
    )
    #expect(fragment.diagram.connectors == diagram.connectors)
  }

  @Test
  func `a selected arrow whose ends are not both copied is left out, and so is its note`() throws {
    let fragment = try Self.copy(["a", "a--b"], of: DragSample.noted())

    let names = Self.names(in: fragment)
    #expect(names.shapes == ["a"])
    #expect(names.connectors.isEmpty)
    #expect(names.notes == ["note-1"])
  }

  @Test
  func `a selected free note is copied free, and nothing else with it`() throws {
    let fragment = try Self.copy(["note-3"], of: DragSample.arranged())

    let names = Self.names(in: fragment)
    #expect(names.shapes.isEmpty)
    #expect(names.notes == ["note-3"])
    #expect(fragment.diagram.notes.first?.pinnedTo == nil)
  }

  @Test(arguments: ["note-1", "note-2"])
  func `a selected note on an item that is not copied is copied free`(note: String) throws {
    let diagram = try DragSample.noted()

    let fragment = try Self.copy([note], of: diagram)

    let names = Self.names(in: fragment)
    #expect(names.shapes.isEmpty)
    #expect(names.connectors.isEmpty)
    #expect(names.notes == [note])
    let copied = try #require(fragment.diagram.notes.first)
    let original = try #require(diagram.notes.first { $0.id.rawValue == note })
    #expect(copied.pinnedTo == nil)
    #expect(copied.text == original.text)
  }

  @Test
  func `a shape whose frame is not copied loses its container, and keeps all else`() throws {
    let diagram = try DragSample.arranged()

    let fragment = try Self.copy(["a"], of: diagram)

    var copied = try #require(fragment.diagram.shapes.first)
    #expect(copied.container == nil)
    var original = try #require(diagram.shapes.first { $0.id.rawValue == "a" })
    copied.position = nil
    original.container = nil
    #expect(copied == original)
  }

  @Test(arguments: [[], ["gone"], ["a--b"]])
  func `nothing selected that the diagram has, or an arrow alone, copies nothing`(
    names: [String],
  ) throws {
    let diagram = try DragSample.arranged()
    let selection = try Set(names.map { name in
      try Sample.identifier(name)
    })

    #expect(
      DiagramFragment(copying: selection, of: diagram, on: DragSample.scene(of: diagram)) == nil,
    )
  }

  @Test
  func `a copy from a diagram never dragged carries every place it was drawn at`() throws {
    let diagram = try DragSample.arranged()
    let scene = DragSample.scene(of: diagram)

    let fragment = try Self.copy(["outer", "c", "note-3"], of: diagram)

    try #require(fragment.diagram.shapes.count == 6)
    try #require(fragment.diagram.connectors.map(\.id.rawValue) == ["a--b", "b--c", "c--d"])
    try #require(fragment.diagram.notes.map(\.id.rawValue) == ["note-1", "note-2", "note-3"])
    for shape in fragment.diagram.shapes {
      let drawn = try DragSample.frame(of: shape.id.rawValue, in: scene).origin
      let isWrapping = ["outer", "inner"].contains(shape.id.rawValue)
      #expect(
        shape.position == (isWrapping ? nil : DiagramPosition(
          point: drawn,
          isPlacedByPerson: false,
        )),
        "\(shape.id)",
      )
    }
    for note in fragment.diagram.notes {
      let drawn = try DragSample.card(of: note.id.rawValue, in: scene).origin
      #expect(note.position == DiagramPosition(point: drawn, isPlacedByPerson: false))
    }
  }

  @Test
  func `a copy from a placed diagram carries the saved places`() throws {
    let diagram = try DragSample.noted()
    let scene = DragSample.scene(of: diagram)

    let fragment = try Self.copy(["a", "b"], of: diagram)

    let byPerson = { (x: Double, y: Double) in
      DiagramPosition(point: Point(x: x, y: y), isPlacedByPerson: true)
    }
    #expect(fragment.diagram.shapes.map(\.position) == [byPerson(0, 0), byPerson(300, 0)])
    let notes = fragment.diagram.notes
    try #require(notes.count == 3)
    #expect(notes[2].position == byPerson(450, 120))
    for note in notes.prefix(2) {
      let drawn = try DragSample.card(of: note.id.rawValue, in: scene).origin
      #expect(note.position == DiagramPosition(point: drawn, isPlacedByPerson: false))
    }
  }
}
