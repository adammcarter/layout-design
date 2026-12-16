import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// What a person sees while a text is edited in place is the painter's text, pixel for pixel:
/// the canvas drawn into a bitmap in a window that is never shown, with no caret drawn and
/// nothing selected unless a test selects it.
@MainActor
struct CanvasTextEditingPixelTests {
  /// Which item's text is edited, and what is typed over it.
  enum Edited: CaseIterable, CustomTestStringConvertible {
    case title
    case titleBesideIcon
    case groupTitle
    case note
    case label

    var name: String {
      switch self {
      case .title: "a"
      case .titleBesideIcon: "i"
      case .groupTitle: "g"
      case .note: "note-1"
      case .label: "a--b"
      }
    }

    var typed: String {
      switch self {
      case .title: "Invoices"
      case .titleBesideIcon: "Pay"
      case .groupTitle: "Billing"
      case .note: "one two three\nfour"
      case .label: "sends"
      }
    }

    var testDescription: String {
      switch self {
      case .title: "a box's title"
      case .titleBesideIcon: "a box's title beside its icon"
      case .groupTitle: "a group's title"
      case .note: "a note of three lines"
      case .label: "an arrow's label"
      }
    }
  }

  /// A zoom and an appearance.
  struct Look: CustomTestStringConvertible, Sendable {
    let zoom: Double
    let isDark: Bool

    static let all = [0.5, 1, 2].flatMap { zoom in
      [false, true].map { isDark in
        Look(zoom: zoom, isDark: isDark)
      }
    }

    var testDescription: String {
      "\(Int(zoom * 100))% \(isDark ? "dark" : "light")"
    }
  }

  private static func stage(
    _ look: Look,
    diagram: Diagram? = nil,
    isKey: Bool = false,
  ) throws -> TextStage {
    try TextStage(
      diagram ?? TextStage.richDiagram(),
      zoom: look.zoom,
      isDark: look.isDark,
      isKey: isKey,
    )
  }

  /// Puts the control's caret after its text, so nothing is selected.
  private static func deselect(in stage: TextStage) throws {
    let control = try stage.control()
    control.setSelectedRange(NSRange(location: control.string.utf16.count, length: 0))
  }

  @Test(arguments: Edited.allCases, Look.all)
  func `starting an edit changes no pixel`(
    edited: Edited,
    look: Look,
  ) throws {
    let stage = try Self.stage(look)
    let before = try stage.picture()

    try stage.edit(edited.name)
    try Self.deselect(in: stage)

    #expect(try stage.picture() == before)
  }

  @Test(arguments: Edited.allCases, Look.all)
  func `ending an edit with the text unchanged, or cancelling after typing, changes no pixel`(
    edited: Edited,
    look: Look,
  ) throws {
    let stage = try Self.stage(look)
    let before = try stage.picture()

    try stage.edit(edited.name)
    try Self.deselect(in: stage)
    try stage.command(#selector(NSResponder.insertNewline(_:)))
    #expect(stage.controls.isEmpty)
    #expect(try stage.picture() == before)

    try stage.edit(edited.name)
    try stage.type(edited.typed)
    try stage.command(#selector(NSResponder.cancelOperation(_:)))
    #expect(stage.controls.isEmpty)
    #expect(try stage.picture() == before)
  }

  @Test(arguments: Edited.allCases, Look.all)
  func `after typing, the canvas is the canvas of the text saved, before and after the save`(
    edited: Edited,
    look: Look,
  ) throws {
    let stage = try Self.stage(look)
    try stage.edit(edited.name)

    try stage.type(edited.typed)

    let typing = try stage.picture()
    let saved = try stage.diagram.applying(stage.session.edits(on: stage.diagram))
    let other = try Self.stage(look, diagram: saved)
    #expect(try typing == (other.picture()))
    try stage.command(#selector(NSResponder.insertNewline(_:)))
    try stage.answer()
    #expect(stage.controls.isEmpty)
    #expect(try stage.picture() == typing)
  }

  /// The rectangles the control's selection covers, in the picture's pixels.
  private static func selectionRects(in stage: TextStage) throws -> [CGRect] {
    let control = try stage.control()
    let layout = try #require(control.layoutManager)
    let container = try #require(control.textContainer)
    let glyphs = layout.glyphRange(for: container)
    var rects: [CGRect] = []
    layout.enumerateEnclosingRects(
      forGlyphRange: glyphs,
      withinSelectedGlyphRange: glyphs,
      in: container,
    ) { rect, _ in
      rects.append(rect)
    }
    let zoom = stage.canvas.magnification
    return rects.map { rect in
      let inDrawing = control.convert(rect, to: stage.canvas.drawing)
      return CGRect(
        x: inDrawing.minX * zoom,
        y: inDrawing.minY * zoom,
        width: inDrawing.width * zoom,
        height: inDrawing.height * zoom,
      )
    }
  }

  /// The scene with the edited text taken out, its editor kept.
  private static func withoutEditedText(_ scene: DiagramScene) throws -> DiagramScene {
    let editor = try #require(scene.textEditor)
    var scene = scene
    for index in scene.shapes.indices where scene.shapes[index].id == editor.item {
      scene.shapes[index].texts.removeAll { $0.role == editor.role }
    }
    for index in scene.connectors.indices where scene.connectors[index].id == editor.item {
      scene.connectors[index].label?.texts.removeAll { $0.role == editor.role }
    }
    for index in scene.notes.indices where scene.notes[index].id == editor.item {
      scene.notes[index].texts = []
    }
    return scene
  }

  @Test(arguments: Edited.allCases, Look.all)
  func `with all the text selected, only the selection is tinted, the painted glyphs under it`(
    edited: Edited,
    look: Look,
  ) throws {
    let plain = try Self.stage(look, isKey: true).picture()
    let stage = try Self.stage(look, isKey: true)
    try stage.edit(edited.name)
    let control = try stage.control()
    try #require(control.selectedRange().length == control.string.utf16.count)

    let selected = try stage.picture()
    let rects = try Self.selectionRects(in: stage)
    try #require(!rects.isEmpty)
    let bare = try Self.withoutEditedText(stage.canvas.scene)
    stage.canvas.scene = bare
    let unpainted = try stage.picture()
    stage.canvas.scene = bare.showing(textEditor: nil)
    let underneath = try stage.picture()

    let edges = rects.map { rect in
      rect.insetBy(dx: -1, dy: -1)
    }
    #expect(selected.differences(from: plain, outside: edges) == 0)
    for rect in rects {
      let inside = rect.insetBy(dx: 1, dy: 1)
      let pairs = zip(underneath.pixels(in: inside), unpainted.pixels(in: inside))
      let tinted = Dictionary(
        pairs.map { under, over in
          (under, [over])
        },
        uniquingKeysWith: +,
      )
      let drawnOver = tinted.filter { _, over in
        Set(over).count > 1
      }
      #expect(
        drawnOver.isEmpty,
        "the control drew pixels of its own over \(drawnOver.count) colours",
      )
      let isTinted = tinted.allSatisfy { under, over in
        !over.contains(under)
      }
      #expect(isTinted, "no tint over the selection")
      let showsGlyphs = selected.pixels(in: inside) != unpainted.pixels(in: inside)
      #expect(showsGlyphs, "no glyph shows through")
    }
  }
}
