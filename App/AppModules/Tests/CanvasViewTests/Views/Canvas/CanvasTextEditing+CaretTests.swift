import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// The control's caret stands where the painter's glyphs are: for every character, the
/// system's own rectangle for a caret before it against the painter's line.
@MainActor
struct CanvasTextEditingCaretTests {
  /// An item whose text is typed over, and the text.
  struct Typing: CustomTestStringConvertible, Sendable {
    let name: String
    let item: String
    let typed: String

    var testDescription: String {
      name
    }
  }

  nonisolated static let lines = [
    Typing(name: "a centred title", item: "a", typed: "Invoices"),
    Typing(
      name: "a centred title wider than its box",
      item: "a",
      typed: "Invoices, refunds & credits",
    ),
    Typing(name: "a title beside an icon", item: "i", typed: "Payments and refunds"),
    Typing(name: "a group's title", item: "g", typed: "Billing and more"),
    Typing(name: "a centred label", item: "a--b", typed: "sends every order"),
    Typing(name: "a centred title ending in a space", item: "a", typed: "Invoices "),
    Typing(name: "a centred label ending in a space", item: "a--b", typed: "sends "),
  ]

  /// A canvas big enough to show all its text at the zoom, so the system's caret rectangles
  /// are never cut to what shows.
  private static func stage(
    _ diagram: Diagram? = nil,
    zoom: Double = 1,
  ) throws -> TextStage {
    try TextStage(diagram, zoom: zoom, size: CGSize(width: 2400, height: 1800))
  }

  /// The control's caret before the character at the index, in the drawing's own points, from
  /// the rectangles the system's layout gives a selection: the left edge of the character's
  /// own, or, after the last character of a line, the one an empty selection there takes, the
  /// one the control draws its caret in. A character's own, so the caret at the start of a
  /// wrapped line is not taken for the one at the end of the line before.
  private static func caret(
    at index: Int,
    isLineEnd: Bool = false,
    in stage: TextStage,
  ) throws -> CGRect {
    let control = try stage.control()
    let layout = try #require(control.layoutManager)
    let container = try #require(control.textContainer)
    let isEnd = isLineEnd || index >= control.string.utf16.count
    let glyph = index < control.string.utf16.count
      ? layout.glyphIndexForCharacter(at: index)
      : layout.numberOfGlyphs
    let range = NSRange(location: glyph, length: isEnd ? 0 : 1)
    var caret: CGRect?
    layout.enumerateEnclosingRects(
      forGlyphRange: range,
      withinSelectedGlyphRange: range,
      in: container,
    ) { rect, stop in
      caret = rect
      stop.pointee = true
    }
    let inControl = try #require(caret).offsetBy(
      dx: control.textContainerOrigin.x,
      dy: control.textContainerOrigin.y,
    )
    return control.convert(inControl, to: stage.canvas.drawing)
  }

  /// Where the painter puts a caret before each character of the text, in the drawing's own
  /// points.
  private static func painted(
    _ text: SceneText,
    in stage: TextStage,
  ) -> [CGPoint] {
    let area = CanvasArea.rect(around: stage.canvas.scene)
    return ScenePainter.caretPoints(in: text).map { point in
      CGPoint(x: point.x - area.minX, y: point.y - area.minY)
    }
  }

  /// The text the painter draws for the editor's item and role.
  private static func drawn(in stage: TextStage) throws -> SceneText {
    let scene = stage.canvas.scene
    let editor = try #require(scene.textEditor)
    let texts = scene.shapes.first { $0.id == editor.item }?.texts
      ?? scene.connectors.first { $0.id == editor.item }?.label?.texts
      ?? []
    return try #require(texts.first { $0.role == editor.role })
  }

  @Test(arguments: lines, [0.5, 1.0, 2.0])
  func `every character's caret is within half a point of where the painter's line puts it`(
    typing: Typing,
    zoom: Double,
  ) throws {
    let stage = try Self.stage(TextStage.richDiagram(), zoom: zoom)
    try stage.edit(typing.item)
    try stage.type(typing.typed)

    let text = try Self.drawn(in: stage)
    try #require(text.text == typing.typed)
    let painted = Self.painted(text, in: stage)
    let reach = 0.5 / zoom
    for (index, point) in painted.enumerated() {
      let caret = try Self.caret(at: index, in: stage)
      #expect(abs(caret.minX - point.x) <= reach, "across at \(index): \(caret.minX) \(point.x)")
      #expect(abs(caret.minY - point.y) <= reach, "down at \(index): \(caret.minY) \(point.y)")
    }
  }

  nonisolated static let noteTexts = [
    "short words that wrap onto a second line and then a third one too",
    "Supercalifragilisticexpialidociousandevenlongerthanthat word",
    "trailing spaces   \nnext line",
    "one\ntwo",
    "one\n\nthree",
    "日本語のテキストはスペースなしで長く続きますので折り返しが必要になります",
    "client-side-rendering-service-with-hyphens-everywhere ok",
  ]

  @Test(arguments: noteTexts, [0.5, 1.0, 2.0])
  func `a note's control breaks its lines where the painter does, each caret within half a point`(
    text: String,
    zoom: Double,
  ) throws {
    let stage = try Self.stage(zoom: zoom)
    try stage.edit("note-1")
    try stage.type(text)

    let scene = stage.canvas.scene
    let editor = try #require(scene.textEditor)
    let note = try #require(scene.notes.first { $0.id == editor.item })
    let control = try stage.control()
    let layout = try #require(control.layoutManager)
    let container = try #require(control.textContainer)
    var fragments: [NSRange] = []
    layout.enumerateLineFragments(
      forGlyphRange: layout.glyphRange(for: container),
    ) { _, _, _, glyphs, _ in
      fragments.append(layout.characterRange(forGlyphRange: glyphs, actualGlyphRange: nil))
    }
    let string = control.string as NSString
    let shown = fragments.map { range in
      string.substring(with: range).trimmingCharacters(in: .whitespacesAndNewlines)
    }
    let pitch = ScenePainter.lineHeight(of: .note) + editor.lineGap
    var lines = Array(repeating: "", count: shown.count)
    for line in note.texts {
      let index = Int(((line.frame.minY - editor.frame.minY) / pitch).rounded())
      try #require(lines.indices.contains(index), "painted line \(index) past the control's")
      lines[index] = line.text
    }
    #expect(shown == lines)

    let reach = 0.5 / zoom
    for line in note.texts {
      let index = Int(((line.frame.minY - editor.frame.minY) / pitch).rounded())
      let points = Self.painted(line, in: stage)
      for (offset, point) in points.enumerated() {
        let caret = try Self.caret(
          at: fragments[index].location + offset,
          isLineEnd: offset == points.count - 1,
          in: stage,
        )
        #expect(abs(caret.minX - point.x) <= reach, "across in line \(index) at \(offset)")
        #expect(abs(caret.minY - point.y) <= reach, "down in line \(index) at \(offset)")
      }
    }
  }

  @Test
  func `typing a title three times its box's widest room never scrolls or clips the control`(
  ) throws {
    let stage = try Self.stage(TextStage.richDiagram())
    try stage.edit("i")
    let first = try Self.painted(Self.drawn(in: stage), in: stage)[0]

    try stage.typeEach(String(repeating: "Invoices and refunds ", count: 7))

    let control = try stage.control()
    let text = try Self.drawn(in: stage)
    #expect(ScenePainter.caretPoints(in: text).last.map { $0.x - text.frame.minX } ?? 0 > 3 * 296)
    let end = try Self.caret(at: control.string.utf16.count, in: stage)
    #expect(control.frame.contains(end.origin))
    #expect(end.minX < control.frame.maxX)
    let layout = try #require(control.layoutManager)
    let container = try #require(control.textContainer)
    #expect(layout.usedRect(for: container).width <= control.bounds.width)
    #expect(control.bounds.origin == .zero)
    #expect(stage.canvas.drawing.bounds.contains(control.frame))
    let start = try Self.caret(at: 0, in: stage)
    #expect(abs(start.minX - first.x) <= 0.5)
    #expect(abs(start.minY - first.y) <= 0.5)
  }
}
