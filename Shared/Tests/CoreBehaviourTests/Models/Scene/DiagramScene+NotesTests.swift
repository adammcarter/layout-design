import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct DiagramSceneNotesTests {
  private static func boxes() throws -> [DiagramShape] {
    try [Sample.box("a", x: 0), Sample.box("b", x: 300)]
  }

  @Test
  func `notes come in diagram order`() throws {
    let scene = try Sample.scene(
      Self.boxes(),
      connectors: [],
      notes: [Sample.note("second", at: .zero), Sample.note("first", at: .zero)],
    )

    #expect(scene.notes.map(\.id.rawValue) == ["second", "first"])
  }

  @Test
  func `a note pinned to a connector with a label points at the label's pill`() throws {
    let scene = try Sample.scene(
      Self.boxes(),
      connectors: [Sample.connector("c", from: "a", to: "b", label: "calls")],
      notes: [Sample.note("n", pinnedTo: "c")],
    )

    let note = try #require(scene.notes.first)

    #expect(note.frame == Rect(x: 175.5, y: -45.5, width: 220, height: 33))
    #expect(note.pin == ScenePin(start: Point(x: 200, y: -12.5), end: Point(x: 200, y: 11.5)))
  }

  @Test
  func `a note pinned to a connector with no label points at the middle of its line`() throws {
    let scene = try Sample.scene(
      Self.boxes(),
      connectors: [Sample.connector("c", from: "a", to: "b")],
      notes: [Sample.note("n", pinnedTo: "c")],
    )

    let note = try #require(scene.notes.first)
    let pin = try #require(note.pin)
    let point = Rect(origin: Point(x: 200, y: 20), size: .zero)

    #expect(pin.end == point.origin)
    #expect(NoteRoomCheck.isOnOutline(pin.start, of: note.frame))
    #expect(note.frame.maxY <= point.minY - 8)
    #expect(NoteRoomCheck.isBeside(note.frame, point))
    #expect(NoteRoomCheck.coversNothingHard(note, in: scene))
    #expect(NoteRoomCheck.crowding(of: note, item: point, in: scene) == 0)
  }

  @Test
  func `notes with no position on one item are stacked above it, the first one nearest`() throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 100, y: 100), Sample.box("b", x: 400, y: 100)],
      connectors: [],
      notes: [
        Sample.note("first", pinnedTo: "a"),
        Sample.note("other", pinnedTo: "b"),
        Sample.note("placed", pinnedTo: "a", at: Point(x: -400, y: 0)),
        Sample.note("second", text: "a\nb", pinnedTo: "a"),
      ],
    )

    #expect(scene.notes.map(\.frame) == [
      Rect(x: 100, y: 43, width: 220, height: 33),
      Rect(x: 400, y: 43, width: 220, height: 33),
      Rect(x: -400, y: 0, width: 220, height: 33),
      Rect(x: 100, y: -15, width: 220, height: 50),
    ])
  }

  @Test
  func `stacked notes get a pin each, side by side, and a placed note keeps the middle`() throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 100, y: 100)],
      connectors: [],
      notes: [
        Sample.note("first", pinnedTo: "a"),
        Sample.note("placed", pinnedTo: "a", at: Point(x: 100, y: 300)),
        Sample.note("second", pinnedTo: "a"),
      ],
    )

    #expect(scene.notes.map(\.pin) == [
      ScenePin(start: Point(x: 142, y: 76), end: Point(x: 142, y: 100)),
      ScenePin(start: Point(x: 150, y: 300), end: Point(x: 150, y: 140)),
      ScenePin(start: Point(x: 158, y: 35), end: Point(x: 158, y: 100)),
    ])
  }

  @Test
  func `notes with no position and no pin are parked in a row under everything else`() throws {
    let scene = try Sample.scene(
      Self.boxes(),
      connectors: [],
      notes: [Sample.note("first"), Sample.note("second")],
    )

    #expect(scene.notes.map(\.frame.origin) == [Point(x: 0, y: 80), Point(x: 244, y: 80)])
    #expect(scene.notes.map(\.pin) == [nil, nil])
  }

  @Test
  func `a parked note in an otherwise empty diagram sits at the origin`() throws {
    let scene = try Sample.scene([], connectors: [], notes: [Sample.note("n")])

    #expect(scene.notes.first?.frame.origin == .zero)
  }

  @Test
  func `bounds take in a note's card and its pin`() throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 0)],
      connectors: [],
      notes: [Sample.note("n", pinnedTo: "a", at: Point(x: -50, y: -60))],
    )

    #expect(scene.notes.first?.pin == ScenePin(
      start: Point(x: 50, y: -27),
      end: Point(x: 50, y: 0),
    ))
    #expect(scene.bounds == Rect(x: -50, y: -60, width: 220, height: 100))
  }
}
