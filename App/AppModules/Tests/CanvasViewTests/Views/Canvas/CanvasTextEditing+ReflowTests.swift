import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// Typing re-flows the scene at every character; the control stays the same one throughout.
@MainActor
struct CanvasTextEditingReflowTests {
  @Test(arguments: ["a", "i", "g", "note-1", "a--b"])
  func `the same control is kept, focused, holding what is typed, its frame following the editor`(
    name: String,
  ) throws {
    let stage = try TextStage(TextStage.richDiagram())
    try stage.edit(name)
    let control = try stage.control()
    let typed = "Invoices and refunds for every order"
    var frames: Set<CGRect> = []

    for count in 1 ... typed.count {
      try stage.type(String(typed[typed.index(typed.startIndex, offsetBy: count - 1)]))

      let prefix = String(typed.prefix(count))
      let editor = try #require(stage.canvas.scene.textEditor)
      #expect(editor.text == prefix)
      #expect(try stage.control() === control)
      #expect(stage.window.firstResponder === control)
      #expect(control.string == prefix)
      #expect(control.selectedRange() == NSRange(location: prefix.utf16.count, length: 0))
      #expect(control.frame.origin == stage.drawingRect(of: editor.frame).origin)
      frames.insert(control.frame)
    }
    #expect(frames.count > 1)
    #expect(stage.changes.count == typed.count)
  }

  /// Where the named shape's top-left corner shows, in the canvas's own points.
  private static func shown(
    _ name: String,
    in stage: TextStage,
  ) throws -> CGPoint {
    let shape = try #require(stage.canvas.scene.shapes.first { $0.id.rawValue == name })
    let corner = stage.drawingRect(of: Rect(origin: shape.frame.origin, size: .zero)).origin
    return stage.canvas.drawing.convert(corner, to: stage.canvas)
  }

  @Test
  func `a drawing that grows as a title is typed keeps every box where it shows`() throws {
    var diagram = try TextStage.diagram()
    var box = try #require(diagram.shapes.first { $0.id.rawValue == "b" })
    box.size = nil
    diagram = try diagram.applying([.changeShape(box)])
    let stage = try TextStage(diagram)
    let before = try ["a", "b"].map { name in
      try Self.shown(name, in: stage)
    }
    let bounds = stage.canvas.scene.bounds

    try stage.edit("b")
    try stage.typeEach("A much longer title for this box")

    #expect(stage.canvas.scene.bounds != bounds)
    let after = try ["a", "b"].map { name in
      try Self.shown(name, in: stage)
    }
    #expect(after == before)
  }
}
