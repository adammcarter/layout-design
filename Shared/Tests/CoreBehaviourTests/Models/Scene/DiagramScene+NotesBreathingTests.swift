import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Room to breathe in the scene: a note with no saved place keeps 8 or more from everything
/// drawn when some spot beside its item lets it, and stays at its spot when nothing comes
/// nearer than 8 there.
struct DiagramSceneNotesBreathingTests {
  /// A box `a` at (100, 100) with something on the spot above it: a box `b` at (150, 50), or
  /// a connector's line at y 50 between boxes at (-300, 30) and (600, 30).
  enum Blocker: CaseIterable, Sendable {
    case shape
    case line

    func scene() throws -> DiagramScene {
      switch self {
      case .shape:
        try Sample.scene(
          [Sample.box("a", x: 100, y: 100), Sample.box("b", x: 150, y: 50)],
          connectors: [],
          notes: [Sample.note("n", pinnedTo: "a")],
        )
      case .line:
        try Sample.scene(
          [
            Sample.box("l", x: -300, y: 30),
            Sample.box("r", x: 600, y: 30),
            Sample.box("a", x: 100, y: 100),
          ],
          connectors: [Sample.connector("c", from: "l", to: "r")],
          notes: [Sample.note("n", pinnedTo: "a")],
        )
      }
    }
  }

  private static func note(
    _ id: String,
    in scene: DiagramScene,
  ) throws -> SceneNote {
    try #require(scene.notes.first { $0.id.rawValue == id })
  }

  /// Whether a card there covers nothing, lies over no line and has nothing nearer than 8.
  private static func hasRoom(
    _ card: Rect,
    item: Rect,
    in scene: DiagramScene,
  ) -> Bool {
    let lines = scene.connectors.map(\.points)
    return NoteRoomCheck.isBeside(card, item)
      && !(NoteRoomCheck.boxes(in: scene) + NoteRoomCheck.labels(in: scene)).contains { wall in
        NoteRoomCheck.covers(card, wall)
      }
      && !lines.contains { line in
        NoteRoomCheck.liesOver(card, line: line)
      }
      && NoteRoomCheck.crowding(of: card, item: item, others: [], in: scene) == 0
  }

  @Test(arguments: Blocker.allCases)
  func `a note pushed off its spot ends 8 or more from everything drawn`(
    blocker: Blocker,
  ) throws {
    let scene = try blocker.scene()
    let note = try Self.note("n", in: scene)
    let item = try #require(Sample.frames(in: scene)["a"])
    let roomy = Rect(x: 100, y: 148, width: 220, height: 33)
    try #require(Self.hasRoom(roomy, item: item, in: scene))
    try #require(!Self.hasRoom(
      NoteRoomCheck.stackSpot(of: note.frame, on: item),
      item: item,
      in: scene,
    ))

    let crowding = NoteRoomCheck.crowding(of: note, item: item, in: scene)

    #expect(NoteRoomCheck.coversNothingHard(note, in: scene))
    #expect(NoteRoomCheck.isBeside(note.frame, item))
    #expect(crowding == 0)
  }

  @Test
  func `a lone note above a shape with a badge stays at its spot, 11 from the badge`() throws {
    var item = try Sample.box("a", x: 100, y: 100)
    item.badge = Sample.badge
    let scene = try Sample.scene([item], connectors: [], notes: [Sample.note("n", pinnedTo: "a")])
    let note = try Self.note("n", in: scene)
    let frame = try #require(Sample.frames(in: scene)["a"])
    let badge = try #require(NoteRoomCheck.badges(in: scene).first)

    #expect(note.frame == Rect(x: 100, y: 43, width: 220, height: 33))
    #expect(badge.minY - note.frame.maxY == 11)
    #expect(NoteRoomCheck.crowding(of: note, item: frame, in: scene) == 0)
  }

  @Test
  func `two notes on one item with nothing in the way still stack 8 apart`() throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 100, y: 100)],
      connectors: [],
      notes: [Sample.note("first", pinnedTo: "a"), Sample.note("second", pinnedTo: "a")],
    )

    #expect(scene.notes.map(\.frame) == [
      Rect(x: 100, y: 43, width: 220, height: 33),
      Rect(x: 100, y: 2, width: 220, height: 33),
    ])
  }
}
