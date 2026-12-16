import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing

struct SceneNoteLayoutTests {
  @Test
  func `a placed note is a card at its position, 220 wide and one line tall`() throws {
    let note = try Sample.sceneNote(Sample.note("n", at: Point(x: 10, y: 20)))

    #expect(note.id.rawValue == "n")
    #expect(note.frame == Rect(x: 10, y: 20, width: 220, height: 33))
    #expect(
      note.texts == [
        SceneText(
          text: "abc",
          role: .note,
          frame: Rect(x: 21, y: 29, width: 198, height: 15),
          isCentered: false,
          isStruckThrough: false,
        ),
      ],
    )
    #expect(note.pin == nil)
  }

  @Test(
    arguments: [
      ("aaaa bbbb cccc dddd eeee ffff gggg", ["aaaa bbbb cccc dddd eeee", "ffff gggg"]),
      ("aaaa bbbb cccc dddd eeee fff", ["aaaa bbbb cccc dddd eeee fff"]),
      (
        "aa " + String(repeating: "a", count: 40) + " bb",
        ["aa", String(repeating: "a", count: 28), String(repeating: "a", count: 12) + " bb"],
      ),
      (String(repeating: "a", count: 29), [String(repeating: "a", count: 28), "a"]),
      (String(repeating: "a", count: 28), [String(repeating: "a", count: 28)]),
      ("a   b", ["a b"]),
      ("  a b  ", ["a b"]),
      ("a\nb", ["a", "b"]),
      ("a\r\nb", ["a", "b"]),
      ("a b\n\n", ["a b"]),
    ],
  )
  func `a note's text is broken into lines that fit the card, a word split only when too wide`(
    text: String,
    lines: [String],
  ) throws {
    let note = try Sample.sceneNote(Sample.note("n", text: text, at: .zero))

    #expect(note.texts.map(\.text) == lines)
    #expect(note.frame.size.height == 18 + Double(lines.count) * 15 + Double(lines.count - 1) * 2)
    #expect(note.texts.map(\.frame.minY) == lines.indices.map { index in
      9 + Double(index) * 17
    })
  }

  @Test
  func `a blank line in a note's text is kept as room, with no text on it`() throws {
    let note = try Sample.sceneNote(Sample.note("n", text: "a\n\nb", at: .zero))

    #expect(note.texts.map(\.text) == ["a", "b"])
    #expect(note.texts.map(\.frame.minY) == [9, 43])
    #expect(note.frame.size.height == 67)
  }

  @Test
  func `a note with no text is an empty card one line tall`() throws {
    let note = try Sample.sceneNote(Sample.note("n", text: "", at: .zero))

    #expect(note.texts.isEmpty)
    #expect(note.frame == Rect(x: 0, y: 0, width: 220, height: 33))
  }

  @Test
  func `a note with no position sits just above the item it is pinned to`() throws {
    let note = try Sample.sceneNote(Sample.note("n", pinnedTo: "a"))

    #expect(note.frame == Rect(x: 100, y: 43, width: 220, height: 33))
    #expect(note.pin == ScenePin(start: Point(x: 150, y: 76), end: Point(x: 150, y: 100)))
  }

  @Test
  func `a pin runs between the nearest sides of the card and the item`() throws {
    let note = try Sample.sceneNote(
      Sample.note("n", pinnedTo: "a", at: Point(x: -300, y: 300)),
    )

    #expect(note.pin == ScenePin(start: Point(x: -80, y: 316.5), end: Point(x: 100, y: 120)))
  }

  @Test
  func `a note whose card lies over its item has no pin`() throws {
    let note = try Sample.sceneNote(
      Sample.note("n", pinnedTo: "a", at: Point(x: 150, y: 120)),
    )

    #expect(note.pin == nil)
  }

  @Test
  func `a pin to an item with a round form ends on its outline`() throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 0, y: 100, form: .diamond)],
      connectors: [],
      notes: [Sample.note("n", pinnedTo: "a", at: Point(x: -40, y: 0))],
    )

    #expect(scene.notes.first?.pin == ScenePin(
      start: Point(x: 50, y: 33),
      end: Point(x: 50, y: 100),
    ))
  }

  @Test
  func `a pin to a round form off its middle carries on to the outline`() throws {
    let scene = try Sample.scene(
      [Sample.box("a", x: 0, y: 100, form: .diamond)],
      connectors: [],
      notes: [Sample.note("n", pinnedTo: "a", at: Point(x: 50, y: 0))],
    )

    #expect(scene.notes.first?.pin == ScenePin(
      start: Point(x: 75, y: 33),
      end: Point(x: 75, y: 110),
    ))
  }
}
