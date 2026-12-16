import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// What else a note with no saved place keeps off: a parked note, a saved note's pin, a
/// frame that holds nothing, badges, a frame's border and a connector's line.
struct DiagramSceneNotesRoomWallsTests {
  private static let boxSize = Size(width: 100, height: 40)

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
  func `a note keeps off the parked row, and the parked note stays where it is today`(
  ) throws {
    let scene = try Sample.scene(
      [
        Sample.box("a", x: 0, y: 100),
        Sample.shape("top", at: Point(x: 0, y: 20), size: Size(width: 340, height: 72)),
      ],
      connectors: [],
      notes: [Sample.note("n", pinnedTo: "a"), Sample.note("parked")],
    )
    let note = try Self.note("n", in: scene)
    let parked = try Self.note("parked", in: scene)

    #expect(parked.frame.origin == Point(x: 0, y: 180))
    #expect(!NoteRoomCheck.covers(note.frame, parked.frame))
    #expect(NoteRoomCheck.coversNothingHard(note, in: scene))
    #expect(try NoteRoomCheck.isBeside(note.frame, Self.frame(of: "a", in: scene)))
  }

  @Test
  func `a note does not lie over the pin of a note with a saved place`() throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 100, y: 100)],
      connectors: [],
      notes: [
        Sample.note("n", pinnedTo: "a"),
        Sample.note("saved", pinnedTo: "a", at: Point(x: 100, y: -100)),
      ],
    )
    let note = try Self.note("n", in: scene)
    let savedPin = try #require(Self.note("saved", in: scene).pin)

    #expect(!NoteRoomCheck.runs(savedPin, through: note.frame))
    #expect(NoteRoomCheck.coversNothingHard(note, in: scene))
    #expect(try NoteRoomCheck.isBeside(note.frame, Self.frame(of: "a", in: scene)))
  }

  @Test
  func `a note keeps off a frame that holds nothing on its spot`() throws {
    let scene = try Sample.scene(
      [
        Sample.box("a", x: 100, y: 100),
        Sample.shape(
          "empty",
          form: .frame,
          title: "G",
          at: Point(x: 90, y: -20),
          size: Size(width: 200, height: 80),
        ),
      ],
      connectors: [],
      notes: [Sample.note("n", pinnedTo: "a")],
    )
    let note = try Self.note("n", in: scene)
    let empty = try Self.frame(of: "empty", in: scene)

    #expect(!NoteRoomCheck.covers(note.frame, empty))
    #expect(NoteRoomCheck.coversNothingHard(note, in: scene))
    #expect(try NoteRoomCheck.isBeside(note.frame, Self.frame(of: "a", in: scene)))
  }

  @Test
  func `a note on a shape with a badge covers no badge, its own item's included`() throws {
    var item = try Sample.box("a", x: 100, y: 100)
    item.badge = Sample.badge
    var other = try Sample.box("c", x: 200, y: 85)
    other.badge = Sample.badge
    let scene = try Sample.scene(
      [item, other],
      connectors: [],
      notes: [Sample.note("n", pinnedTo: "a")],
    )
    let note = try Self.note("n", in: scene)
    let badges = NoteRoomCheck.badges(in: scene)

    #expect(badges.count == 2)
    #expect(!badges.contains { badge in
      NoteRoomCheck.covers(note.frame, badge)
    })
    #expect(NoteRoomCheck.coversNothingHard(note, in: scene))
    #expect(try NoteRoomCheck.isBeside(note.frame, Self.frame(of: "a", in: scene)))
  }

  @Test
  func `a note near a connector's badge keeps off it`() throws {
    var connector = try Sample.connector("c", from: "a", to: "b", label: "calls")
    connector.badge = Sample.badge
    let scene = try Sample.scene(
      [Sample.box("a", x: 0), Sample.box("b", x: 700), Sample.box("d", x: 430, y: 60)],
      connectors: [connector],
      notes: [Sample.note("n", pinnedTo: "d")],
    )
    let note = try Self.note("n", in: scene)
    let badges = NoteRoomCheck.badges(in: scene)

    #expect(badges.count == 1)
    #expect(!badges.contains { badge in
      NoteRoomCheck.covers(note.frame, badge)
    })
    #expect(NoteRoomCheck.coversNothingHard(note, in: scene))
    #expect(try NoteRoomCheck.isBeside(note.frame, Self.frame(of: "d", in: scene)))
  }

  @Test
  func `a note keeps off a frame that holds nothing even where it fits wholly inside it`(
  ) throws {
    let scene = try Sample.scene(
      [
        Sample.box("a", x: 100, y: 100),
        Sample.shape(
          "empty",
          form: .frame,
          title: "G",
          at: Point(x: 60, y: -100),
          size: Size(width: 300, height: 190),
        ),
      ],
      connectors: [],
      notes: [Sample.note("n", pinnedTo: "a")],
    )
    let note = try Self.note("n", in: scene)
    let item = try Self.frame(of: "a", in: scene)
    let empty = try Self.frame(of: "empty", in: scene)
    let stackSpot = NoteRoomCheck.stackSpot(of: note.frame, on: item)

    try #require(NoteRoomCheck.isWhollyInside(stackSpot, empty))
    #expect(!NoteRoomCheck.covers(note.frame, empty))
    #expect(NoteRoomCheck.coversNothingHard(note, in: scene))
    #expect(NoteRoomCheck.isBeside(note.frame, item))
  }

  @Test
  func `a note on a shape just inside a frame does not straddle the frame's border`() throws {
    let scene = try Sample.scene(
      [
        Sample.shape("group", form: .frame, title: "Group"),
        Sample.shape(
          "left",
          at: Point(x: 0, y: 100),
          size: Size(width: 100, height: 40),
          container: "group",
        ),
        Sample.shape(
          "a",
          at: Point(x: 400, y: 100),
          size: Size(width: 100, height: 40),
          container: "group",
        ),
      ],
      connectors: [],
      notes: [Sample.note("n", pinnedTo: "a")],
    )
    let note = try Self.note("n", in: scene)
    let item = try Self.frame(of: "a", in: scene)
    let group = try Self.frame(of: "group", in: scene)
    let stackSpot = NoteRoomCheck.stackSpot(of: note.frame, on: item)

    try #require(NoteRoomCheck.straddles(stackSpot, group))
    #expect(!NoteRoomCheck.straddles(note.frame, group))
    #expect(NoteRoomCheck.coversNothingHard(note, in: scene))
    #expect(NoteRoomCheck.isBeside(note.frame, item))
  }

  @Test
  func `a note does not lie over a connector's line`() throws {
    let scene = try Sample.scene(
      [
        Sample.box("l", x: -300, y: 30),
        Sample.box("r", x: 600, y: 30),
        Sample.box("a", x: 100, y: 100),
      ],
      connectors: [Sample.connector("c", from: "l", to: "r")],
      notes: [Sample.note("n", pinnedTo: "a")],
    )
    let note = try Self.note("n", in: scene)
    let item = try Self.frame(of: "a", in: scene)
    let line = try #require(scene.connectors.first?.points)
    let stackSpot = NoteRoomCheck.stackSpot(of: note.frame, on: item)

    try #require(NoteRoomCheck.liesOver(stackSpot, line: line))
    #expect(!NoteRoomCheck.liesOver(note.frame, line: line))
    #expect(NoteRoomCheck.coversNothingHard(note, in: scene))
    #expect(NoteRoomCheck.isBeside(note.frame, item))
  }

  @Test
  func `a note keeps off a two-line label that reaches past the room its line keeps`(
  ) throws {
    let scene = try Sample.scene(
      [Sample.box("l", x: -100), Sample.box("r", x: 400), Sample.box("a", x: 100, y: 60)],
      connectors: [
        Sample.connector("c", from: "l", to: "r", label: "calls", subtitle: "async and slow"),
      ],
      notes: [Sample.note("n", pinnedTo: "a")],
    )
    let note = try Self.note("n", in: scene)
    let item = try Self.frame(of: "a", in: scene)
    let label = try #require(NoteRoomCheck.labels(in: scene).first)

    try #require(label == Rect(x: 144, y: 4.5, width: 112, height: 31))
    #expect(!NoteRoomCheck.covers(note.frame, label))
    #expect(NoteRoomCheck.coversNothingHard(note, in: scene))
    #expect(NoteRoomCheck.isBeside(note.frame, item))
  }

  @Test
  func `a note on a shape well inside a frame stays at its clear spot, inside the frame`(
  ) throws {
    let scene = try Sample.scene(
      [
        Sample.shape("group", form: .frame, title: "Group"),
        Sample.shape("p", at: Point(x: 0, y: 100), size: Self.boxSize, container: "group"),
        Sample.shape("q", at: Point(x: 600, y: 100), size: Self.boxSize, container: "group"),
        Sample.shape("r", at: Point(x: 0, y: 400), size: Self.boxSize, container: "group"),
        Sample.shape("a", at: Point(x: 300, y: 300), size: Self.boxSize, container: "group"),
      ],
      connectors: [],
      notes: [Sample.note("n", pinnedTo: "a")],
    )
    let note = try Self.note("n", in: scene)
    let item = try Self.frame(of: "a", in: scene)
    let group = try Self.frame(of: "group", in: scene)
    let stackSpot = NoteRoomCheck.stackSpot(of: note.frame, on: item)

    try #require(NoteRoomCheck.isWhollyInside(stackSpot, group))
    #expect(note.frame == stackSpot)
  }
}
