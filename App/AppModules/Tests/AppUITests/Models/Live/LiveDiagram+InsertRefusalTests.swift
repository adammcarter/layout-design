import AppKit
import CanvasView
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CorePresets
import DiagramFiles
import Foundation
import Testing
@testable import AppUI

/// An insert waits while anything is under way.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramInsertRefusalTests {
  private typealias Insert = LiveDiagramInsertTests

  private static let shown = Insert.shown

  /// A gesture under way.
  enum Busy: CaseIterable, CustomTestStringConvertible {
    case drag
    case resize
    case link
    case selectionBox
    case textEdit

    var testDescription: String {
      switch self {
      case .drag: "a drag"
      case .resize: "a resize"
      case .link: "an arrow being drawn"
      case .selectionBox: "a selection box"
      case .textEdit: "a text being edited"
      }
    }
  }

  @Test(arguments: Busy.allCases)
  func `nothing is inserted while busy`(busy: Busy) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try LiveDiagramDeleteTests.select(["a", "b"], in: live)
    try #require(live.canInsert && live.canConnect)
    let middle = try DropStage.middle(of: "a", in: live)
    switch busy {
    case .drag:
      _ = try DropStage.drag("a", by: Point(x: 30, y: 30), in: live)
    case .resize:
      try LiveDiagramDeleteTests.select(["a"], in: live)
      let handle = try #require(live.scene.handles.first)
      live.pointer(.pressed(point: handle.point, slop: 3, extending: false))
      live.pointer(.moved(to: DropStage.moved(handle.point, by: 20, 20)))
    case .link:
      try LiveDiagramDeleteTests.select(["a"], in: live)
      let dot = try #require(live.scene.linkDot)
      live.pointer(.pressed(point: dot.centre(outBy: 18), slop: 3, extending: false))
      live.pointer(.moved(to: Point(x: 900, y: 900)))
    case .selectionBox:
      live.pointer(.pressed(point: Point(x: -300, y: -300), slop: 3, extending: true))
      live.pointer(.moved(to: Point(x: -250, y: -250)))
    case .textEdit:
      live.pointer(.doubleClicked(point: middle, slop: 3))
    }
    let before = try stage.saved()

    #expect(!live.canInsert)
    #expect(!live.canConnect)
    live.insert(.service, visibleArea: Self.shown)
    live.insertNote(visibleArea: Self.shown)
    live.connectSelection()

    #expect(try stage.saved() == before)
    #expect(stage.undoManager.steps == 0)
    await stage.end()
  }
}
