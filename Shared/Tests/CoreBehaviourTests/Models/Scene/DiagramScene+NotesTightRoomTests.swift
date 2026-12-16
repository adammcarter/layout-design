import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// A wall that a note's room to breathe does not already keep it off: the padding of a frame's
/// title, beside a note's spot in a pocket where every spot that covers nothing has something
/// nearer than 8.
struct DiagramSceneNotesTightRoomTests {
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
  func `a note keeps off a title's padding where every clear spot is crowded`() throws {
    // The frame wraps its shapes from (0, 0) to (660, 465). Its shapes and two walls outside
    // it leave a box a at (16, 65) room only in a strip along the frame's top, where the
    // note's spot lies 1 under the title's text, within its padding.
    let scene = try Sample.scene(
      [
        Sample.shape("group", form: .frame, title: "Group"),
        Sample.shape(
          "a",
          at: Point(x: 16, y: 65),
          size: Size(width: 100, height: 40),
          container: "group",
        ),
        Sample.shape(
          "p",
          at: Point(x: 244, y: 40),
          size: Size(width: 400, height: 400),
          container: "group",
        ),
        Sample.shape(
          "f",
          at: Point(x: 124, y: 49),
          size: Size(width: 112, height: 400),
          container: "group",
        ),
        Sample.shape(
          "g",
          at: Point(x: 16, y: 113),
          size: Size(width: 108, height: 336),
          container: "group",
        ),
        Sample.shape("above", at: Point(x: -600, y: -1000), size: Size(width: 2000, height: 990)),
        Sample.shape("left", at: Point(x: -1000, y: -10), size: Size(width: 990, height: 2000)),
      ],
      connectors: [],
      notes: [Sample.note("n", pinnedTo: "a")],
    )
    let note = try Self.note("n", in: scene)
    let item = try Self.frame(of: "a", in: scene)
    let title = try #require(NoteRoomCheck.titles(in: scene).first)
    let text = title.insetBy(horizontal: 8, vertical: 3)
    let stackSpot = NoteRoomCheck.stackSpot(of: note.frame, on: item)

    try #require(Self.frame(of: "group", in: scene) == Rect(x: 0, y: 0, width: 660, height: 465))
    try #require(NoteRoomCheck.covers(stackSpot, title))
    try #require(!NoteRoomCheck.covers(stackSpot, text))
    #expect(!NoteRoomCheck.covers(note.frame, title))
    #expect(NoteRoomCheck.coversNothingHard(note, in: scene))
    #expect(NoteRoomCheck.isBeside(note.frame, item))
  }
}
