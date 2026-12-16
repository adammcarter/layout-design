import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// A note inserted with one box or arrow selected is pinned to it where the scene's own room
/// search puts a new note on it; with anything else selected, or nothing, it is free, around
/// the point.
struct CanvasSessionNoteInsertingTests {
  /// A note to insert, empty, waiting for a place and an id.
  static func blank() throws -> DiagramNote {
    try Sample.note("template", text: "")
  }

  /// A session with the named items selected, one click each, Shift held after the first.
  static func selecting(
    _ names: [String],
    of diagram: Diagram,
  ) throws -> CanvasSession {
    let scene = DragSample.scene(of: diagram)
    var session = CanvasSession()
    for (index, name) in names.enumerated() {
      try session.click(
        at: TextSample.middle(of: name, in: scene),
        extending: index > 0,
        on: scene,
        of: diagram,
      )
    }
    return session
  }

  /// The session's note insertion around the point, and the diagram once it is saved.
  static func insert(
    around centre: Point,
    into diagram: Diagram,
    selecting names: [String],
  ) throws -> (insertion: Insertion, after: Diagram) {
    let session = try selecting(names, of: diagram)
    try #require(session.selection.count == names.count)
    let insertion = try #require(
      session.noteInsertion(
        of: blank(),
        around: centre,
        on: DragSample.scene(of: diagram),
        of: diagram,
        measurer: FixedWidthMeasurer(),
      ),
    )
    return try (insertion, diagram.applying(insertion.edits))
  }

  @Test(arguments: ["a", "c", "a--b"])
  func `with one box or arrow selected the note is pinned to it where the scene puts a new note`(
    name: String,
  ) throws {
    let diagram = try DragSample.noted(placed: true)
    let before = DragSample.scene(of: diagram)

    let (insertion, after) = try Self.insert(
      around: Point(x: 900, y: 900),
      into: diagram,
      selecting: [name],
    )

    #expect(insertion.item.rawValue == "note-4")
    let note = try #require(after.notes.last)
    #expect(note.id == insertion.item)
    #expect(note.pinnedTo?.rawValue == name)
    #expect(note.text.isEmpty)
    #expect(note.position?.isPlacedByPerson == false)
    var unplaced = try Self.blank()
    unplaced.id = insertion.item
    unplaced.pinnedTo = note.pinnedTo
    let found = try DragSample.card(
      of: "note-4",
      in: DragSample.scene(of: diagram.applying([.addNote(unplaced)])),
    )
    #expect(note.position?.point == found.origin)
    let scene = DragSample.scene(of: after)
    #expect(try DragSample.card(of: "note-4", in: scene) == found)
    for card in before.notes {
      #expect(try DragSample.card(of: card.id.rawValue, in: scene) == card.frame)
    }
  }

  @Test(arguments: [[], ["a", "b"], ["note-3"], ["a", "note-3"]])
  func `with nothing, two things or a note selected, the note is free around the point`(
    names: [String],
  ) throws {
    let diagram = try DragSample.noted(placed: true)
    let centre = Point(x: 900, y: 900)

    let (insertion, after) = try Self.insert(around: centre, into: diagram, selecting: names)

    let note = try #require(after.notes.last)
    #expect(note.id == insertion.item)
    #expect(note.pinnedTo == nil)
    #expect(note.position?.isPlacedByPerson == true)
    let card = try DragSample.card(of: insertion.item.rawValue, in: DragSample.scene(of: after))
    #expect(card.center == centre)
  }

  @Test
  func `a free note at a covered point lands where it covers nothing`() throws {
    let diagram = try DragSample.noted(placed: true)
    let scene = DragSample.scene(of: diagram)
    let centre = try DragSample.middle(of: "b", in: scene)

    let (insertion, after) = try Self.insert(around: centre, into: diagram, selecting: [])

    let card = try DragSample.card(of: insertion.item.rawValue, in: DragSample.scene(of: after))
    for wall in scene.shapes.map(\.frame) + scene.notes.map(\.frame) {
      #expect(CanvasSessionInsertingTests.gap(card, wall) >= 40 - 0.5, "\(card) is near \(wall)")
    }
  }

  @Test
  func `on a diagram never dragged a note insert moves nothing already there`() throws {
    let diagram = try DragSample.noted(placed: false)
    let before = DragSample.scene(of: diagram)

    let (_, after) = try Self.insert(around: Point(x: 900, y: 900), into: diagram, selecting: ["a"])

    let scene = DragSample.scene(of: after)
    for shape in before.shapes {
      #expect(try DragSample.frame(of: shape.id.rawValue, in: scene) == shape.frame)
    }
    for card in before.notes {
      #expect(try DragSample.card(of: card.id.rawValue, in: scene) == card.frame)
    }
    #expect(after.shapes.allSatisfy { $0.position != nil })
    #expect(after.notes.allSatisfy { $0.position != nil })
  }
}
