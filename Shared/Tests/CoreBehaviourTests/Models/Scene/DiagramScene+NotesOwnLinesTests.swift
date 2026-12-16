import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

/// Room to breathe and a note's own item in the scene: a connector that leaves the note's
/// box, or the connector the note is on, keeps 8 or more from the note's card like any other
/// line.
struct DiagramSceneNotesOwnLinesTests {
  /// Whether every stretch of the line lies 8 or more from the card, across or down,
  /// whichever gap is the wider, less the give.
  private static func keeps8(
    _ line: [Point],
    from card: Rect,
  ) -> Bool {
    zip(line, line.dropFirst()).allSatisfy { start, end in
      let gap = max(
        max(min(start.x, end.x) - card.maxX, card.minX - max(start.x, end.x)),
        max(min(start.y, end.y) - card.maxY, card.minY - max(start.y, end.y)),
      )
      return gap >= 8 - NoteRoomCheck.give
    }
  }

  @Test
  func `a note on a box keeps 8 from the connector leaving the box's top under its spot`(
  ) throws {
    // `b` sits straight above `a`, so the connector leaves `a`'s top at x 150 and runs up
    // through the note's spot, (100, 43) to (320, 76).
    let scene = try Sample.scene(
      [Sample.box("a", x: 100, y: 100), Sample.box("b", x: 100, y: -200)],
      connectors: [Sample.connector("c", from: "a", to: "b")],
      notes: [Sample.note("n", pinnedTo: "a")],
    )
    let note = try #require(scene.notes.first)
    let line = try #require(scene.connectors.first?.points)
    let item = try #require(Sample.frames(in: scene)["a"])
    try #require(NoteRoomCheck.liesOver(
      NoteRoomCheck.stackSpot(of: note.frame, on: item),
      line: line,
    ))

    #expect(NoteRoomCheck.coversNothingHard(note, in: scene))
    #expect(NoteRoomCheck.isBeside(note.frame, item))
    #expect(Self.keeps8(line, from: note.frame))
  }

  @Test(arguments: [true, false])
  func `a note on an upright connector with no label keeps 8 from its line`(
    runsDown: Bool,
  ) throws {
    // `b` sits straight below `a`: the connector runs straight down, or up, at x 150, and
    // the note's spot today has its left edge on it.
    let scene = try Sample.scene(
      [Sample.box("a", x: 100, y: 0), Sample.box("b", x: 100, y: 300)],
      connectors: [
        runsDown
          ? Sample.connector("c", from: "a", to: "b")
          : Sample.connector("c", from: "b", to: "a"),
      ],
      notes: [Sample.note("n", pinnedTo: "c")],
    )
    let note = try #require(scene.notes.first)
    let line = try #require(scene.connectors.first?.points)
    let pin = try #require(note.pin)
    try #require(line.allSatisfy { $0.x == 150 })

    #expect(NoteRoomCheck.coversNothingHard(note, in: scene))
    #expect(NoteRoomCheck.isBeside(note.frame, Rect(origin: pin.end, size: .zero)))
    #expect(Self.keeps8(line, from: note.frame))
  }
}
