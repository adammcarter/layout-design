import CanvasView
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import DiagramFiles
import Foundation
import Testing
@testable import AppUI

@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramTypingTests {
  /// A click on the named box's middle, then a double-click there.
  private static func doubleClick(
    _ name: String,
    in live: LiveDiagram,
  ) throws {
    let middle = try DropStage.middle(of: name, in: live)
    live.pointer(.pressed(point: middle, slop: 3, extending: false))
    live.pointer(.released(point: middle))
    live.pointer(.doubleClicked(point: middle, slop: 3))
  }

  /// The double-click above, then the field ending as the outcome says.
  private static func type(
    _ outcome: TextEditOutcome,
    into name: String,
    in live: LiveDiagram,
  ) throws {
    try doubleClick(name, in: live)
    live.textEdit(outcome)
  }

  /// The boxes placed by a person, with a text shape `t` reading "Label" under them.
  private static func withTextShape() throws -> Diagram {
    try DropStage.diagram(placed: true).applying([
      .addShape(
        DiagramShape(
          id: DropStage.identifier("t"),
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
          position: DiagramPosition(point: Point(x: 0, y: 200), isPlacedByPerson: true),
          size: nil,
          presetName: nil,
        ),
      ),
    ])
  }

  private static func title(
    of name: String,
    in diagram: Diagram,
  ) -> String? {
    diagram.shapes.first { $0.id.rawValue == name }?.title
  }

  @Test
  func `a double-click shows the field, and a new title is saved in one call and reopened`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live

    let saved = try await stage.edits {
      try Self.doubleClick("a", in: live)
      let editor = try #require(live.scene.textEditor)
      #expect(try editor.item == (DropStage.identifier("a")))
      #expect(editor.text == "Box a")
      live.textEdit(.ended(text: "Orders"))
    }

    #expect(saved.count == 1)
    #expect(Self.title(of: "a", in: live.diagram) == "Orders")
    #expect(live.scene.textEditor == nil)
    #expect(live.scene.shapes.flatMap(\.texts).contains { $0.text == "Orders" })
    let reopened = try stage.reread()
    #expect(Self.title(of: "a", in: reopened) == "Orders")
    await stage.end()
  }

  @Test(arguments: [TextEditOutcome.cancelled, .ended(text: "Box a")])
  func `a cancel, or the same text, saves nothing and takes the field away`(
    outcome: TextEditOutcome,
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live

    let saved = try await stage.edits {
      try Self.type(outcome, into: "a", in: live)
    }

    #expect(saved.isEmpty)
    #expect(live.scene.textEditor == nil)
    #expect(!live.canUndo)
    await stage.end()
  }

  @Test
  func `each change shows at once, and the save is one call of the last shown, showing the same`(
  ) async throws {
    let inFile = try DropStage.diagram(placed: false)
    let stage = try await DropStage.open(inFile)
    let live = stage.live
    let origins = Dictionary(
      uniqueKeysWithValues: live.scene.shapes.map { shape in
        (shape.id, shape.frame.origin)
      },
    )
    let typed = "Invoices"
    var shown: DiagramScene?

    let saved = try await stage.edits {
      try Self.doubleClick("a", in: live)
      for end in typed.indices.dropFirst() + [typed.endIndex] {
        let text = String(typed[..<end])
        live.textEdit(.changed(text: text))
        #expect(live.scene.textEditor?.text == text)
        #expect(live.scene.shapes.flatMap(\.texts).contains { $0.text == text })
        #expect(!live.session.isAwaitingSave)
      }
      shown = live.scene.showing(textEditor: nil).selecting([])
      live.textEdit(.ended(text: typed))
    }

    #expect(saved.count == 1)
    #expect(live.scene == shown)
    #expect(live.session.selection.isEmpty)
    var shape = try #require(inFile.shapes.first { $0.id.rawValue == "a" })
    shape.title = typed
    let pins = inFile.shapes.compactMap { shape -> DiagramEdit? in
      origins[shape.id].map { origin in
        .move(shape.id, to: DiagramPosition(point: origin, isPlacedByPerson: false))
      }
    }
    let expected = try inFile.applying([.changeShape(shape)] + pins)
    #expect(saved.first == expected)
    await stage.end()
  }

  @Test
  func `a cancel after typing shows the first scene again exactly, and saves nothing`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: false))
    let live = stage.live
    var first: DiagramScene?

    let saved = try await stage.edits {
      try Self.doubleClick("a", in: live)
      first = live.scene.showing(textEditor: nil).selecting([])
      live.textEdit(.changed(text: "A much longer title"))
      #expect(live.scene.showing(textEditor: nil) != first)
      live.textEdit(.cancelled)
    }

    #expect(saved.isEmpty)
    #expect(live.scene == first)
    #expect(live.session.selection.isEmpty)
    #expect(!live.canUndo)
    await stage.end()
  }

  @Test
  func `undo gives the bytes before the typing, redo the bytes after, named Typing`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: false))
    let live = stage.live
    let before = try stage.saved()
    try Self.type(.ended(text: "A much longer title"), into: "a", in: live)
    let after = try stage.saved()
    #expect(after != before)
    #expect(live.history.undoName == .typing)
    #expect(live.words(for: .undo) == "Typing")

    LiveDiagramUndoTests.undo(live)
    #expect(try stage.saved() == before)
    #expect(live.words(for: .redo) == "Typing")

    LiveDiagramUndoTests.redo(live)
    #expect(try stage.saved() == after)
    await stage.end()
  }

  @Test
  func `a text the diagram's rules refuse goes back and records nothing`() async throws {
    let inFile = try Self.withTextShape()
    let stage = try await DropStage.open(inFile)
    let live = stage.live

    try Self.type(.ended(text: ""), into: "t", in: live)

    #expect(try stage.reread() == inFile)
    #expect(live.diagram == inFile)
    #expect(!live.canUndo)
    #expect(live.scene.textEditor == nil)
    #expect(live.scene.paintedTexts.contains { $0.text == "Label" })
    #expect(!live.session.isAwaitingSave)
    await stage.end()
  }

  @Test
  func `undo and redo wait while a text is being edited`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try LiveDiagramUndoTests.drop("b", by: Point(x: 0, y: 60), in: live)
    try LiveDiagramUndoTests.drop("c", by: Point(x: 0, y: 60), in: live)
    LiveDiagramUndoTests.undo(live)
    let current = try stage.saved()
    try Self.doubleClick("a", in: live)

    live.undo()
    let afterUndo = try stage.saved()
    live.redo()

    #expect(afterUndo == current)
    #expect(try stage.saved() == current)
    #expect(live.history.undoName == .move)
    #expect(live.history.redoName == .move)
    #expect(live.session.isEditingText)
    #expect(live.scene.textEditor != nil)
    await stage.end()
  }
}
