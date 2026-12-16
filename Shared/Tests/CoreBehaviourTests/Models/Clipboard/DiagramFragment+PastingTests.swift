import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// The batch that pastes a fragment: new ids, what it points at, its order, its places, and
/// the pins that keep the rest still.
struct DiagramFragmentPastingTests {
  private typealias Copying = DiagramFragmentCopyingTests

  /// The batch pasting the fragment into the diagram as the window draws it.
  private static func paste(
    _ fragment: DiagramFragment,
    into diagram: Diagram,
    step: Int = 1,
  ) -> [DiagramEdit] {
    fragment.pasting(into: diagram, on: DragSample.scene(of: diagram), step: step)
  }

  /// The ids the batch adds, in order, with what each points at: a shape's container, a
  /// connector's ends joined by "->", a note's item.
  private static func added(by edits: [DiagramEdit]) -> [(String, String?)] {
    edits.compactMap { edit in
      switch edit {
      case let .addShape(shape):
        (shape.id.rawValue, shape.container?.rawValue)
      case let .addConnector(connector):
        (connector.id.rawValue, connector.from.rawValue + "->" + connector.to.rawValue)
      case let .addNote(note):
        (note.id.rawValue, note.pinnedTo?.rawValue)
      default:
        nil
      }
    }
  }

  /// The ids the batch adds, as a set.
  private static func addedIdentifiers(by edits: [DiagramEdit]) -> Set<String> {
    Set(added(by: edits).map(\.0))
  }

  /// The edits after the adds.
  private static func rest(of edits: [DiagramEdit]) -> [DiagramEdit] {
    Array(edits.dropFirst(added(by: edits).count))
  }

  /// The move that holds the item where the scene drew it, not placed by a person.
  private static func pin(
    _ name: String,
    in scene: DiagramScene,
  ) throws -> DiagramEdit {
    let shape = scene.shapes.first { $0.id.rawValue == name }
    let note = scene.notes.first { $0.id.rawValue == name }
    let origin = try #require(shape?.frame.origin ?? note?.frame.origin)
    return try .move(
      Sample.identifier(name),
      to: DiagramPosition(point: origin, isPlacedByPerson: false),
    )
  }

  @Test
  func `a paste adds each item with a new readable id, its ends and pins re-pointed`() throws {
    let diagram = try DragSample.noted()
    let scene = DragSample.scene(of: diagram)
    let fragment = try Copying.copy(["a", "b"], of: diagram)

    let edits = Self.paste(fragment, into: diagram)

    let added = Self.added(by: edits)
    #expect(added.map(\.0) == ["abc", "abc-2", "abc--abc-2", "note-4", "note-5", "note-6"])
    #expect(added.map(\.1) == [nil, nil, "abc->abc-2", "abc", "abc--abc-2", "abc-2"])
    #expect(try Self.rest(of: edits) == [
      Self.pin("note-1", in: scene),
      Self.pin("note-2", in: scene),
    ])
    let pasted = try diagram.applying(edits)
    #expect(pasted.shapes.count == 5)
    #expect(pasted.notes.count == 6)
  }

  @Test
  func `pasting the same fragment three times gives three distinct sets of ids`() throws {
    var diagram = try DragSample.noted()
    let fragment = try Copying.copy(["a", "b"], of: diagram)
    var sets: [Set<String>] = []

    for step in 1 ... 3 {
      let edits = Self.paste(fragment, into: diagram, step: step)
      sets.append(Self.addedIdentifiers(by: edits))
      diagram = try diagram.applying(edits)
    }

    #expect(sets.map(\.count) == [6, 6, 6])
    #expect(Set(sets.joined()).count == 18)
    #expect(diagram.shapes.count + diagram.connectors.count + diagram.notes.count == 7 + 18)
  }

  @Test
  func `a pasted group holds its pasted shapes, to any depth`() throws {
    let diagram = try DragSample.arranged()
    let fragment = try Copying.copy(["outer"], of: diagram)
    let long = Sample.text(count: 16)

    let edits = Self.paste(fragment, into: diagram)

    let added = Self.added(by: edits)
    #expect(added.map(\.0) == ["abc", "abc-2", "abc-3", long, "abc-4", "abc-3--" + long, "note-4"])
    #expect(added.map(\.1) == [nil, "abc", "abc-2", "abc-2", "abc", "abc-3->" + long, long])
    #expect(throws: Never.self) {
      try diagram.applying(edits)
    }
  }

  @Test
  func `frames are added before what they hold, whatever the fragment's order`() throws {
    let child = try Sample.shape(
      "child",
      title: "Child",
      at: Point(x: 10, y: 10),
      container: "frame",
    )
    let frame = try Sample.shape("frame", form: .frame, title: "Frame")
    let fragment = try DiagramFragment(
      Diagram(
        title: "Out of order",
        direction: .down,
        shapes: [child, frame],
        connectors: [],
        notes: [],
      ),
    )
    let empty = Diagram(title: "Empty", direction: .down)

    let edits = Self.paste(fragment, into: empty)

    #expect(Self.added(by: edits).map(\.0) == ["frame", "child"])
    let pasted = try empty.applying(edits)
    #expect(try pasted.shapes.last?.container == Sample.identifier("frame"))
  }

  @Test
  func `a paste into a diagram never dragged pins every one of its unplaced boxes and notes`(
  ) throws {
    let source = try DragSample.noted()
    let fragment = try Copying.copy(["c"], of: source)
    let diagram = try DragSample.arranged()
    let scene = DragSample.scene(of: diagram)

    let edits = Self.paste(fragment, into: diagram)

    let pinned = ["a", "b", "c", "d", "e", "sized", "note-1", "note-2", "note-3"]
    #expect(try Self.rest(of: edits) == pinned.map { name in try Self.pin(name, in: scene) })
    #expect(Self.added(by: edits).map(\.0) == ["abc"])
  }

  @Test(arguments: [1, 2, 3])
  func `each pasted box and note lands at its copied place moved by the step's offset`(
    step: Int,
  ) throws {
    let diagram = try DragSample.noted()
    let fragment = try Copying.copy(["a", "b"], of: diagram)
    let offset = 20 * Double(step)

    let edits = Self.paste(fragment, into: diagram, step: step)

    let moved = { (position: DiagramPosition?) in
      position.map { position in
        DiagramPosition(
          point: Point(x: position.point.x + offset, y: position.point.y + offset),
          isPlacedByPerson: true,
        )
      }
    }
    let pasted = try diagram.applying(edits)
    let shapePlaces = fragment.diagram.shapes.map { shape in
      moved(shape.position)
    }
    let notePlaces = fragment.diagram.notes.map { note in
      moved(note.position)
    }
    #expect(pasted.shapes.suffix(2).map(\.position) == shapePlaces)
    #expect(pasted.notes.suffix(3).map(\.position) == notePlaces)
    let before = DragSample.scene(of: diagram)
    let after = DragSample.scene(of: pasted)
    let pairs = [("a", "abc"), ("b", "abc-2")]
    for (copied, copy) in pairs {
      let original = try DragSample.frame(of: copied, in: before)
      let landed = try DragSample.frame(of: copy, in: after)
      #expect(landed.origin == Point(x: original.origin.x + offset, y: original.origin.y + offset))
      #expect(landed.size == original.size)
    }
    for (copied, copy) in [("note-1", "note-4"), ("note-2", "note-5"), ("note-3", "note-6")] {
      let original = try DragSample.card(of: copied, in: before)
      let landed = try DragSample.card(of: copy, in: after)
      #expect(landed.origin == Point(x: original.origin.x + offset, y: original.origin.y + offset))
    }
  }

  @Test
  func `on a diagram never dragged, a paste moves nothing already there and its group wraps`(
  ) throws {
    let diagram = try DragSample.arranged()
    let before = DragSample.scene(of: diagram)
    let fragment = try Copying.copy(["outer", "note-3"], of: diagram)

    let after = try DragSample.scene(of: diagram.applying(Self.paste(fragment, into: diagram)))

    let framesBefore = Sample.frames(in: before)
    let framesAfter = Sample.frames(in: after)
    for (name, frame) in framesBefore {
      #expect(framesAfter[name] == frame, "\(name)")
    }
    let notesAfter = Dictionary(
      uniqueKeysWithValues: after.notes.map { note in
        (note.id.rawValue, note.frame)
      },
    )
    for note in before.notes {
      #expect(notesAfter[note.id.rawValue] == note.frame, "\(note.id)")
    }
    let group = try #require(framesAfter["abc"])
    for held in ["abc-2", "abc-3", Sample.text(count: 16), "abc-4"] {
      let frame = try #require(framesAfter[held])
      #expect(group.minX < frame.minX && frame.maxX < group.maxX, "\(held)")
      #expect(group.minY < frame.minY && frame.maxY < group.maxY, "\(held)")
    }
  }

  @Test
  func `a paste into another diagram points only at what it adds`() throws {
    let fragment = try Copying.copy(["a", "b"], of: DragSample.noted())
    let other = try Diagram(
      title: "Other",
      direction: .down,
      shapes: [Sample.box("x", x: 0), Sample.box("y", x: 300)],
      connectors: [Sample.connector("x--y", from: "x", to: "y")],
      notes: [Sample.note("memo", pinnedTo: "x", at: Point(x: 0, y: 100))],
    )

    let edits = Self.paste(fragment, into: other)

    let added = Self.added(by: edits)
    let addedIdentifiers = Set(added.map(\.0))
    #expect(added.count == 6)
    #expect(Self.rest(of: edits).isEmpty)
    for (_, target) in added {
      let ends = target.map { target in
        target.split(separator: "->").map(String.init)
      } ?? []
      for end in ends {
        #expect(addedIdentifiers.contains(end), "\(end)")
      }
    }
    let pasted = try other.applying(edits)
    #expect(Array(pasted.shapes.prefix(2)) == other.shapes)
    #expect(pasted.notes.first == other.notes.first)
  }

  @Test
  func `an empty fragment pastes nothing, not even pins, into a diagram never dragged`() throws {
    let diagram = try DragSample.arranged()
    let fragment = DiagramFragment(Diagram(title: "Nothing", direction: .down))

    #expect(Self.paste(fragment, into: diagram).isEmpty)
  }

  @Test
  func `a note copied free from an item left behind is pasted free`() throws {
    let diagram = try DragSample.noted()
    let fragment = try Copying.copy(["note-1"], of: diagram)

    let edits = Self.paste(fragment, into: diagram)

    #expect(Self.added(by: edits).map(\.0) == ["note-4"])
    #expect(Self.added(by: edits).map(\.1) == [nil])
  }
}
