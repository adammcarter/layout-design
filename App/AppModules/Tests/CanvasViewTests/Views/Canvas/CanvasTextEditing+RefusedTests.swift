import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// A text the diagram's rules refuse, a text shape's title emptied or made only spaces, is
/// still what the canvas draws for the item: never the old words under an empty control.
@MainActor
struct CanvasTextEditingRefusedTests {
  typealias Look = CanvasTextEditingPixelTests.Look

  /// `TextStage.richDiagram()` with a text shape `t` reading "Label", placed by a person and
  /// sized to its words.
  private static func diagram() throws -> Diagram {
    try TextStage.richDiagram().applying([
      .addShape(
        DiagramShape(
          id: ItemIdentifier(validating: "t"),
          form: .textOnly,
          title: "Label",
          subtitle: "",
          detail: "",
          icon: nil,
          fill: nil,
          outline: DiagramStroke(color: nil, width: 0, pattern: .solid),
          cornerRadius: 0,
          badge: nil,
          isCrossedOut: false,
          container: nil,
          position: DiagramPosition(point: Point(x: 300, y: 450), isPlacedByPerson: true),
          size: nil,
          presetName: nil,
        ),
      ),
    ])
  }

  private static func stage(
    _ look: Look,
    isKey: Bool = true,
  ) throws -> TextStage {
    try TextStage(diagram(), zoom: look.zoom, isDark: look.isDark, isKey: isKey)
  }

  /// The text shape as the scene draws it.
  private static func shape(in scene: DiagramScene) throws -> SceneShape {
    try #require(scene.shapes.first { $0.id.rawValue == "t" })
  }

  /// The control's caret before its first character, in the drawing's own points: the
  /// first glyph's own rectangle, or the empty line's when it holds no text.
  private static func firstCaret(in stage: TextStage) throws -> CGRect {
    let control = try stage.control()
    let layout = try #require(control.layoutManager)
    let container = try #require(control.textContainer)
    layout.ensureLayout(for: container)
    var caret = layout.extraLineFragmentRect
    if !control.string.isEmpty {
      let range = NSRange(location: 0, length: 1)
      layout.enumerateEnclosingRects(
        forGlyphRange: range,
        withinSelectedGlyphRange: range,
        in: container,
      ) { rect, stop in
        caret = rect
        stop.pointee = true
      }
    }
    let inControl = caret.offsetBy(
      dx: control.textContainerOrigin.x,
      dy: control.textContainerOrigin.y,
    )
    return control.convert(inControl, to: stage.canvas.drawing)
  }

  @Test(arguments: ["", "   "], Look.all)
  func `a text shape emptied paints none of its old words, its caret where the first glyph was`(
    typed: String,
    look: Look,
  ) throws {
    let bare = try Self.stage(look, isKey: false)
    var scene = bare.scene()
    let index = try #require(scene.shapes.firstIndex { $0.id.rawValue == "t" })
    scene.shapes[index].texts.removeAll { $0.role == .title }
    bare.canvas.scene = scene
    let expected = try bare.picture()
    let stage = try Self.stage(look)
    let before = try Self.shape(in: stage.scene())
    let old = try #require(before.texts.first { $0.role == .title })
    try stage.edit("t")

    try stage.type(typed)
    stage.resignKey()

    #expect(try stage.control().string == typed)
    #expect(try stage.picture() == expected)
    let frame = try Self.shape(in: stage.canvas.scene).frame
    #expect(frame.origin == before.frame.origin)
    #expect(frame.size.height == before.frame.size.height)
    #expect(frame.size.width >= before.frame.size.width)
    let area = CanvasArea.rect(around: stage.canvas.scene)
    let first = try #require(ScenePainter.caretPoints(in: old).first)
    let caret = try Self.firstCaret(in: stage)
    let reach = 0.5 / look.zoom
    #expect(abs(caret.minX - (first.x - area.minX)) <= reach)
    #expect(abs(caret.minY - (first.y - area.minY)) <= reach)
  }

  @Test(arguments: Look.all)
  func `typing after emptying re-flows as usual, and ending empty shows the original again`(
    look: Look,
  ) throws {
    let original = try Self.stage(look, isKey: false).picture()
    let stage = try Self.stage(look)
    try stage.edit("t")
    try stage.type("")
    let typed = "Labels and more"

    try stage.type(typed)

    stage.resignKey()
    let saved = try stage.diagram.applying(stage.session.edits(on: stage.diagram))
    let other = try TextStage(saved, zoom: look.zoom, isDark: look.isDark, isKey: false)
    #expect(try stage.picture() == other.picture())
    stage.becomeKey()
    try stage.control().selectAll(nil)
    try stage.type("")
    try stage.command(#selector(NSResponder.insertNewline(_:)))
    #expect(stage.reports == [.ended(text: "")])
    #expect(stage.session.isAwaitingSave)
    stage.refuse()
    #expect(stage.controls.isEmpty)
    #expect(try stage.picture() == original)
  }
}
