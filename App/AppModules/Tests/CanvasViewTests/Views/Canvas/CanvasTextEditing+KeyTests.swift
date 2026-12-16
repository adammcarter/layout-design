import AppKit
import CanvasRender
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import CanvasView

/// While the control's window is not the key window, the control shows no selection, since
/// AppKit would draw its own opaque one over the painted glyphs: the selection is held when
/// the window stops being key and put back when it becomes key again.
@MainActor
struct CanvasTextEditingKeyTests {
  @Test(arguments: ["a", "i", "g", "note-1", "a--b"], [1.0, 2.0])
  func `with all the text selected, the window resigning key leaves no pixel of the editor`(
    name: String,
    zoom: Double,
  ) throws {
    let plain = try TextStage(TextStage.richDiagram(), zoom: zoom, isKey: true).picture()
    let stage = try TextStage(TextStage.richDiagram(), zoom: zoom, isKey: true)
    try stage.edit(name)
    let control = try stage.control()
    try #require(control.selectedRange().length == control.string.utf16.count)

    stage.resignKey()

    #expect(control.selectedRange().length == 0)
    #expect(try stage.picture() == plain)
  }

  @Test(arguments: [NSRange(location: 0, length: 6), NSRange(location: 1, length: 3)])
  func `becoming key again puts back exactly the range that was selected`(
    range: NSRange,
  ) throws {
    let stage = try TextStage(isKey: true)
    try stage.edit("a")
    let control = try stage.control()
    control.setSelectedRange(range)

    stage.resignKey()
    #expect(control.selectedRange() == NSRange(location: NSMaxRange(range), length: 0))
    stage.becomeKey()

    #expect(control.selectedRange() == range)
  }

  @Test(arguments: ["a", "note-1", "a--b"])
  func `a control made in a window that is not key selects nothing, then all once it is key`(
    name: String,
  ) throws {
    let stage = try TextStage(isKey: false)

    let editor = try stage.edit(name)

    let control = try stage.control()
    let length = editor.text.utf16.count
    #expect(stage.window.firstResponder === control)
    #expect(control.selectedRange() == NSRange(location: length, length: 0))
    stage.becomeKey()
    #expect(control.selectedRange() == NSRange(location: 0, length: length))
  }

  @Test
  func `resigning and becoming key report nothing, end nothing, change no text, keep the undo`(
  ) throws {
    let stage = try TextStage(isKey: true)
    try stage.edit("a")
    try stage.type("Invoices")
    let control = try stage.control()

    stage.resignKey()
    stage.becomeKey()

    #expect(stage.reports.isEmpty)
    #expect(stage.changes == ["Invoices"])
    #expect(try stage.control() === control)
    #expect(control.string == "Invoices")
    #expect(stage.window.firstResponder === control)
    let undone = stage.window.firstResponder?.tryToPerform(NSSelectorFromString("undo:"), with: nil)
    #expect(undone == true)
    #expect(control.string == "Orders")
    #expect(stage.reports.isEmpty)
  }

  @Test
  func `a text changed while the window is not key keeps its own caret when the window is key`(
  ) throws {
    let stage = try TextStage(isKey: true)
    try stage.edit("a")
    let control = try stage.control()
    stage.resignKey()

    try stage.type("s")
    try #require(control.string == "Orderss")
    stage.becomeKey()

    #expect(control.selectedRange() == NSRange(location: 7, length: 0))
    #expect(stage.changes == ["Orderss"])
  }

  @Test
  func `an edit ended while the window is not key leaves nothing behind for the next`() throws {
    let stage = try TextStage(isKey: true)
    try stage.edit("a")
    stage.resignKey()
    let removed = try stage.diagram.applying([.remove(ItemIdentifier(validating: "a"))])

    stage.change(to: removed)
    #expect(stage.controls.isEmpty)
    stage.becomeKey()
    stage.resignKey()
    let editor = try stage.edit("note-1")

    let control = try stage.control()
    let length = editor.text.utf16.count
    #expect(control.selectedRange() == NSRange(location: length, length: 0))
    stage.becomeKey()
    #expect(control.selectedRange() == NSRange(location: 0, length: length))
    #expect(stage.reports.isEmpty)
  }
}
