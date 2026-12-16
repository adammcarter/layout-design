import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Notes with no saved place, pinned to an item, find room beside it covering nothing.
struct DiagramSceneNotesRoomTests {
  private static func note(
    _ id: String,
    in scene: DiagramScene,
  ) throws -> SceneNote {
    try #require(scene.notes.first { $0.id.rawValue == id })
  }

  private static func frame(
    of id: String,
    in scene: DiagramScene,
  ) throws -> Rect {
    try #require(Sample.frames(in: scene)[id])
  }

  @Test
  func `a note whose spot above its box is taken by a shape covers nothing, beside the box`(
  ) throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 100, y: 100), Sample.box("b", x: 150, y: 50)],
      connectors: [],
      notes: [Sample.note("n", pinnedTo: "a")],
    )
    let note = try Self.note("n", in: scene)
    let item = try Self.frame(of: "a", in: scene)
    let pin = try #require(note.pin)

    #expect(NoteRoomCheck.coversNothingHard(note, in: scene))
    #expect(NoteRoomCheck.isBeside(note.frame, item))
    #expect(NoteRoomCheck.isOnOutline(pin.start, of: note.frame))
    #expect(NoteRoomCheck.isOnOutline(pin.end, of: item))
  }

  @Test
  func `a note whose spot above its box is taken by a connector's label covers no label`(
  ) throws {
    let scene = try Sample.scene(
      [Sample.box("l", x: -100), Sample.box("r", x: 400), Sample.box("a", x: 100, y: 60)],
      connectors: [Sample.connector("c", from: "l", to: "r", label: "calls")],
      notes: [Sample.note("n", pinnedTo: "a")],
    )
    let note = try Self.note("n", in: scene)
    let item = try Self.frame(of: "a", in: scene)
    let labels = NoteRoomCheck.labels(in: scene)

    #expect(labels.count == 1)
    #expect(!labels.contains { label in
      NoteRoomCheck.covers(note.frame, label)
    })
    #expect(NoteRoomCheck.coversNothingHard(note, in: scene))
    #expect(NoteRoomCheck.isBeside(note.frame, item))
    #expect(note.pin != nil)
  }

  @Test
  func `a note on a shape inside a frame does not cover the frame's title`() throws {
    let scene = try Sample.scene(
      [
        Sample.shape("group", form: .frame, title: "Group"),
        Sample.shape(
          "a",
          at: Point(x: 100, y: 100),
          size: Size(width: 100, height: 40),
          container: "group",
        ),
      ],
      connectors: [],
      notes: [Sample.note("n", pinnedTo: "a")],
    )
    let note = try Self.note("n", in: scene)
    let item = try Self.frame(of: "a", in: scene)
    let titles = NoteRoomCheck.titles(in: scene)

    #expect(titles.count == 1)
    #expect(!titles.contains { title in
      NoteRoomCheck.covers(note.frame, title)
    })
    #expect(NoteRoomCheck.coversNothingHard(note, in: scene))
    #expect(NoteRoomCheck.isBeside(note.frame, item))
  }

  @Test
  func `a note with a saved place over a shape stays exactly there`() throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 100, y: 100), Sample.box("b", x: 150, y: 50)],
      connectors: [],
      notes: [Sample.note("n", pinnedTo: "a", at: Point(x: 120, y: 60))],
    )

    #expect(try Self.note("n", in: scene).frame.origin == Point(x: 120, y: 60))
  }

  @Test
  func `a note with no place keeps off a saved note that comes later in the diagram`(
  ) throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 100, y: 100)],
      connectors: [],
      notes: [
        Sample.note("n", pinnedTo: "a"),
        Sample.note("saved", at: Point(x: 100, y: 43)),
      ],
    )
    let note = try Self.note("n", in: scene)
    let saved = try Self.note("saved", in: scene)

    #expect(saved.frame.origin == Point(x: 100, y: 43))
    #expect(!NoteRoomCheck.covers(note.frame, saved.frame))
    #expect(try NoteRoomCheck.isBeside(note.frame, Self.frame(of: "a", in: scene)))
  }

  @Test
  func `two notes on one box whose spot is taken cover neither each other nor the shape`(
  ) throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 100, y: 100), Sample.box("b", x: 150, y: 50)],
      connectors: [],
      notes: [Sample.note("first", pinnedTo: "a"), Sample.note("second", pinnedTo: "a")],
    )
    let item = try Self.frame(of: "a", in: scene)

    #expect(scene.notes.allSatisfy { note in
      NoteRoomCheck.coversNothingHard(note, in: scene)
    })
    #expect(scene.notes.allSatisfy { note in
      NoteRoomCheck.isBeside(note.frame, item)
    })
  }

  @Test(arguments: ["calls", ""])
  func `a note on a connector whose spot is taken by a shape covers no shape`(
    label: String,
  ) throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 0), Sample.box("b", x: 300), Sample.box("x", x: 250, y: -50)],
      connectors: [Sample.connector("c", from: "a", to: "b", label: label)],
      notes: [Sample.note("n", pinnedTo: "c")],
    )
    let note = try Self.note("n", in: scene)
    let pin = try #require(note.pin)
    let item = scene.connectors.first?.label?.frame ?? Rect(origin: pin.end, size: .zero)

    #expect(NoteRoomCheck.coversNothingHard(note, in: scene))
    #expect(NoteRoomCheck.isBeside(note.frame, item))
  }

  @Test
  func `a note pinned to nothing is still parked under the shapes and connectors`() throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 0), Sample.box("b", x: 300), Sample.box("x", x: 30, y: -50)],
      connectors: [],
      notes: [Sample.note("pinned", pinnedTo: "a"), Sample.note("parked")],
    )
    let parked = try Self.note("parked", in: scene)

    #expect(parked.frame.origin == Point(x: 0, y: 80))
    #expect(parked.pin == nil)
  }

  @Test
  func `the same diagram gives the same scene twice`() throws {
    let shapes = try [
      Sample.box("a", x: 100, y: 100),
      Sample.box("b", x: 150, y: 50),
      Sample.box("c", x: 400, y: 100),
    ]
    let connectors = try [Sample.connector("ac", from: "a", to: "c", label: "calls")]
    let notes = try [
      Sample.note("first", pinnedTo: "a"),
      Sample.note("second", text: "a\nb", pinnedTo: "a"),
      Sample.note("third", pinnedTo: "ac"),
    ]

    let scene = try Sample.scene(shapes, connectors: connectors, notes: notes)
    let again = try Sample.scene(shapes, connectors: connectors, notes: notes)

    #expect(scene == again)
  }
}
