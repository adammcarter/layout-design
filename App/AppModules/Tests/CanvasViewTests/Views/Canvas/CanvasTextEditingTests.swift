import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

@MainActor
struct CanvasTextEditingTests {
  @Test(arguments: ["a", "note-1", "a--b"])
  func `a scene with an editor gets one system text control over its text, focused, all selected`(
    name: String,
  ) throws {
    let stage = try TextStage()
    try #require(stage.controls.isEmpty)

    let editor = try stage.edit(name)

    let control = try stage.control()
    let frame = stage.drawingRect(of: editor.frame)
    #expect(control.frame.origin == frame.origin)
    #expect(control.frame.width >= frame.width)
    #expect(control.frame.height >= frame.height)
    #expect(control.string == editor.text)
    #expect(stage.window.firstResponder === control)
    #expect(control.selectedRange() == NSRange(location: 0, length: editor.text.utf16.count))
    let font = ScenePainter.font(for: editor.role) as NSFont
    #expect(control.font?.fontName == font.fontName)
    #expect(control.font?.pointSize == font.pointSize)
    #expect(control.textContainerInset == .zero)
    #expect(control.textContainer?.lineFragmentPadding == 0)
    #expect(!control.drawsBackground)
    #expect(!control.isRichText)
    #expect(control.writingToolsBehavior == .none)
    #expect(control.allowsUndo)
  }

  @Test(arguments: ["a", "note-1", "a--b"])
  func `the control draws its text in no colour, its caret in accent, its selection see-through`(
    name: String,
  ) throws {
    let stage = try TextStage()

    try stage.edit(name)

    let control = try stage.control()
    let storage = try #require(control.textStorage)
    var colors: [NSColor] = []
    storage.enumerateAttribute(
      .foregroundColor,
      in: NSRange(location: 0, length: storage.length),
    ) { value, _, _ in
      colors.append((value as? NSColor) ?? .textColor)
    }
    #expect(colors.allSatisfy { $0.alphaComponent == 0 })
    #expect((control.typingAttributes[.foregroundColor] as? NSColor)?.alphaComponent == 0)
    #expect(control.insertionPointColor == NSColor.controlAccentColor)
    let selection = control.selectedTextAttributes
    #expect(selection[.foregroundColor] == nil)
    let tint = try #require(selection[.backgroundColor] as? NSColor)
    #expect(tint == NSColor.controlAccentColor.withAlphaComponent(0.3))
  }

  @Test(arguments: [0.5, 2.0])
  func `at any zoom the control sits over the same scene line`(zoom: Double) throws {
    let stage = try TextStage(zoom: zoom)

    let editor = try stage.edit("a")

    let control = try stage.control()
    #expect(control.frame.origin == stage.drawingRect(of: editor.frame).origin)
    let onCanvas = stage.canvas.drawing.convert(control.frame, to: stage.canvas)
    #expect(abs(onCanvas.height - editor.frame.size.height * zoom) < 1e-6)
  }

  @Test
  func `each change of the text is reported as it is typed, and no ending with it`() throws {
    let stage = try TextStage()
    try stage.edit("a")

    try stage.typeEach("Inv")

    #expect(stage.changes == ["I", "In", "Inv"])
    #expect(stage.reports.isEmpty)
  }

  @Test
  func `the Return key reports the text once, and the control goes when the scene's editor goes`(
  ) throws {
    let stage = try TextStage()
    try stage.edit("a")
    try stage.type("Invoices")

    try stage.command(#selector(NSResponder.insertNewline(_:)))

    #expect(stage.reports == [.ended(text: "Invoices")])
    #expect(stage.controls.count == 1)
    try stage.answer()
    #expect(stage.controls.isEmpty)
    #expect(stage.reports == [.ended(text: "Invoices")])
  }

  @Test
  func `the Escape key reports a cancel once, and the control goes`() throws {
    let stage = try TextStage()
    try stage.edit("a")
    try stage.type("Invoices")

    try stage.command(#selector(NSResponder.cancelOperation(_:)))

    #expect(stage.reports == [.cancelled])
    #expect(stage.controls.isEmpty)
  }

  @Test
  func `after Return, losing first responder reports nothing more`() throws {
    let stage = try TextStage()
    try stage.edit("a")
    try stage.type("Invoices")
    try stage.command(#selector(NSResponder.insertNewline(_:)))

    stage.window.makeFirstResponder(nil)

    #expect(stage.reports == [.ended(text: "Invoices")])
  }

  @Test
  func `losing first responder reports the text once`() throws {
    let stage = try TextStage()
    try stage.edit("a--b")
    try stage.type("sends")

    stage.window.makeFirstResponder(nil)
    try stage.answer()

    #expect(stage.reports == [.ended(text: "sends")])
    #expect(stage.controls.isEmpty)
  }

  @Test
  func `a click elsewhere on the canvas reports the text before the press`() throws {
    let stage = try TextStage()
    try stage.edit("a")
    try stage.type("Invoices")

    try stage.canvas.mouseDown(with: stage.event(.leftMouseDown, atDrawing: CGPoint(x: 5, y: 5)))

    #expect(stage.reports == [.ended(text: "Invoices")])
    #expect(stage.told == ["text", "pressed"])
  }

  @Test
  func `a double-click elsewhere reports the text first, then is sent as the double-click`(
  ) throws {
    let stage = try TextStage()
    try stage.edit("a")
    try stage.type("Invoices")
    let point = CGPoint(x: 5, y: 5)

    try stage.canvas.mouseDown(with: stage.event(.leftMouseDown, atDrawing: point, clickCount: 2))

    #expect(stage.reports == [.ended(text: "Invoices")])
    #expect(stage.told == ["text", "doubleClicked"])
  }

  @Test
  func `undo in the control takes back the typing there, and ends nothing`() throws {
    let stage = try TextStage()
    try stage.edit("a")
    try stage.type("Invoices")
    let control = try stage.control()
    #expect(stage.window.firstResponder?.undoManager?.canUndo == true)

    let undone = stage.window.firstResponder?.tryToPerform(NSSelectorFromString("undo:"), with: nil)

    #expect(undone == true)
    #expect(control.string == "Orders")
    #expect(stage.changes.last == "Orders")
    #expect(stage.reports.isEmpty)
    #expect(try stage.control() === control)
  }

  @Test
  func `the control's typing never reaches the window's own undo`() throws {
    let stage = try TextStage()
    try stage.edit("a")
    try stage.type("Invoices")
    try stage.command(#selector(NSResponder.insertNewline(_:)))
    try stage.answer()

    #expect(stage.window.undoManager?.canUndo != true)
  }

  @Test
  func `a note's control wraps and takes Option-Return as a line break`() throws {
    let stage = try TextStage()
    try stage.edit("note-1")
    try stage.type("one")

    try stage.command(#selector(NSResponder.insertNewlineIgnoringFieldEditor(_:)))
    try stage.type("two")

    let control = try stage.control()
    #expect(control.textContainer?.size.width == 198)
    #expect(control.string == "one\ntwo")
    #expect(stage.reports.isEmpty)
    try stage.command(#selector(NSResponder.insertNewline(_:)))
    #expect(stage.reports == [.ended(text: "one\ntwo")])
  }

  @Test(arguments: ["a", "a--b"])
  func `a box's and an arrow's control take Return as the end and no line break`(
    name: String,
  ) throws {
    let stage = try TextStage()
    try stage.edit(name)
    try stage.type("one")

    try stage.command(#selector(NSResponder.insertNewlineIgnoringFieldEditor(_:)))

    #expect(try stage.control().string == "one")
    #expect(stage.reports.isEmpty)
    try stage.command(#selector(NSResponder.insertNewline(_:)))
    #expect(stage.reports == [.ended(text: "one")])
  }

  @Test(arguments: ["a", "a--b"])
  func `a line break pasted into a box's or an arrow's text comes in as a space`(
    name: String,
  ) throws {
    let stage = try TextStage()
    try stage.edit(name)

    try stage.type("one\ntwo\r\nthree")

    #expect(try stage.control().string == "one two three")
    #expect(stage.changes.last == "one two three")
  }

  @Test
  func `a line break pasted into a note's text stays a line break`() throws {
    let stage = try TextStage()
    try stage.edit("note-1")

    try stage.type("one\ntwo")

    #expect(try stage.control().string == "one\ntwo")
  }

  @Test
  func `another item moving keeps the same control and what was typed, over the same text`(
  ) throws {
    let stage = try TextStage()
    try stage.edit("a")
    let control = try stage.control()
    try stage.type("Inv")
    let editor = try #require(stage.canvas.scene.textEditor)
    let before = control.frame
    let moved = try stage.diagram.applying([
      .move(
        ItemIdentifier(validating: "b"),
        to: DiagramPosition(point: Point(x: -200, y: -150), isPlacedByPerson: true),
      ),
    ])

    stage.canvas.scene = stage.scene(of: moved).showing(textEditor: editor)

    #expect(try stage.control() === control)
    #expect(control.string == "Inv")
    #expect(control.frame.origin == stage.drawingRect(of: editor.frame).origin)
    #expect(control.frame != before)
    #expect(stage.reports.isEmpty)
  }
}
