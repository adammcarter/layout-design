import AppKit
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
struct LiveDiagramClipboardTests {
  private typealias Paste = LiveDiagramPasteTests

  /// What can be under way when Cut, Copy or Paste is chosen.
  enum Busy: CaseIterable {
    case drag
    case selectionBox
    case textEdit
  }

  /// What can be on the pasteboard that pastes nothing.
  enum Unpastable: CaseIterable {
    /// Another app's text, and nothing of the app's type.
    case foreign
    /// Data of the app's type that is not a diagram.
    case malformed
    /// A diagram of the app's type holding nothing.
    case empty
  }

  /// Whether Cut, Copy and Paste can be chosen, in that order.
  private static func choosable(_ live: LiveDiagram) -> [Bool] {
    [live.canPerform(.cut), live.canPerform(.copy), live.canPerform(.paste)]
  }

  /// A diagram with boxes `p` and `q`, titled "Box p" and "Box q", placed by a person, and
  /// nothing in common with `DropStage.diagram(placed:)`.
  private static func other() throws -> Diagram {
    let boxes = try DropStage.diagram(placed: true)
    let shapes = try ["p", "q"].enumerated().map { index, name in
      var shape = boxes.shapes[index]
      shape.id = try DropStage.identifier(name)
      shape.title = "Box \(name)"
      return shape
    }
    return try Diagram(title: "Other", direction: .down, shapes: shapes, connectors: [], notes: [])
  }

  @Test
  func `cut and copy can be chosen with a selection, paste once the pasteboard holds items`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    #expect(Self.choosable(live) == [false, false, false])

    try LiveDiagramDeleteTests.select(["a"], in: live)
    #expect(Self.choosable(live) == [true, true, false])
    live.copy()
    #expect(Self.choosable(live) == [true, true, true])

    live.pointer(.pressed(point: Point(x: -300, y: -300), slop: 3, extending: false))
    live.pointer(.released(point: Point(x: -300, y: -300)))
    try #require(live.session.selection.isEmpty)
    #expect(Self.choosable(live) == [false, false, true])
    await stage.end()
  }

  @Test(arguments: Busy.allCases)
  func `nothing is cut, copied or pasted while something is under way`(busy: Busy) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try LiveDiagramDeleteTests.select(["a"], in: live)
    live.copy()
    let change = stage.pasteboard.changeCount
    let middle = try DropStage.middle(of: "a", in: live)
    switch busy {
    case .drag:
      _ = try DropStage.drag("a", by: Point(x: 30, y: 0), in: live)
    case .selectionBox:
      live.pointer(.pressed(point: Point(x: -300, y: -300), slop: 3, extending: true))
      live.pointer(.moved(to: Point(x: -280, y: -280)))
    case .textEdit:
      live.pointer(.doubleClicked(point: middle, slop: 3))
      try #require(live.session.isEditingText)
    }

    #expect(Self.choosable(live) == [false, false, false])
    live.copy()
    live.cut()
    live.paste()

    #expect(stage.pasteboard.changeCount == change)
    #expect(!live.diagram.shapes.contains { shape in
      shape.id.rawValue.hasPrefix("box")
    })
    #expect(live.diagram.shapes.contains { $0.id.rawValue == "a" })
    #expect(live.history.undoName != .paste)
    #expect(live.history.undoName != .cut)
    await stage.end()
  }

  @Test
  func `with nothing selected, Copy and Cut leave the pasteboard as it was`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    stage.pasteboard.clearContents()
    stage.pasteboard.setString("theirs", forType: .string)
    let change = stage.pasteboard.changeCount
    let before = try stage.saved()

    live.copy()
    live.cut()

    #expect(stage.pasteboard.changeCount == change)
    #expect(stage.pasteboard.string(forType: .string) == "theirs")
    #expect(try stage.saved() == before)
    #expect(!live.canUndo)
    await stage.end()
  }

  @Test(arguments: Unpastable.allCases)
  func `another app's data, malformed or empty items paste nothing, commit nothing, record nothing`(
    unpastable: Unpastable,
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: false))
    let live = stage.live
    stage.pasteboard.clearContents()
    switch unpastable {
    case .foreign:
      stage.pasteboard.setString("Hello", forType: .string)
    case .malformed:
      stage.pasteboard.setData(Data("{\"format\": 2}".utf8), forType: DiagramClipboard.itemsType)
    case .empty:
      try stage.pasteboard.setData(
        DiagramFile.encode(Diagram(title: "Nothing", direction: .down)),
        forType: DiagramClipboard.itemsType,
      )
    }
    let before = try stage.saved()

    #expect(live.canPerform(.paste) == (unpastable != .foreign))
    live.paste()

    #expect(try stage.saved() == before)
    #expect(stage.undoManager.steps == 0)
    #expect(!live.canUndo)
    await stage.end()
  }

  @Test
  func `a copy pastes into another window's document, and still pastes once its window is gone`(
  ) async throws {
    let pasteboard = NSPasteboard.withUniqueName()
    defer {
      pasteboard.releaseGlobally()
    }

    let target = try await DropStage.open(Self.other(), pasteboard: pasteboard)
    weak var gone: LiveDiagram?
    let firstDocument: DiagramDocument
    let firstBytes: Data
    do {
      let source = try await DropStage.open(DropStage.diagram(placed: true), pasteboard: pasteboard)
      gone = source.live
      firstDocument = try #require(source.live.document)
      firstBytes = try source.saved()
      try LiveDiagramDeleteTests.select(["a", "b"], in: source.live)
      source.live.copy()
      Paste.paste(target.live)
      #expect(try source.saved() == firstBytes)
      await source.end()
    }
    #expect(gone == nil)

    Paste.paste(target.live)

    let inFile = try DiagramFile.decode(target.saved())
    let names = ["p", "q", "box-a", "box-b", "box-a-2", "box-b-2"]
    #expect(inFile.shapes.map(\.id.rawValue) == names)
    #expect(inFile.connectors.map(\.id.rawValue) == ["box-a--box-b", "box-a-2--box-b-2"])
    #expect(try Paste.place(of: "box-a-2", in: inFile) == Paste.byPerson(40, 40))
    #expect(try DiagramDocument.contents(of: firstDocument.diagram) == firstBytes)
    await target.end()
  }
}
