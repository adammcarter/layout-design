import CanvasView
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Foundation
import Testing
@testable import AppUI

/// When the selection bar shows and when its controls can be used, and the arrow its Connect
/// arms, through the window's diagram.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramSelectionTests {
  /// A window's diagram over `SelectionStage.placed()` with the named items selected.
  private static func live(selecting names: [String]) throws -> LiveDiagram {
    let live = try LiveDiagram(diagram: SelectionStage.placed(), measurer: MockTextMeasurer())
    try ArrangeStage.select(names, in: live)
    return live
  }

  // MARK: When the bar shows

  @Test(arguments: [
    ["api"],
    ["oval"],
    ["g"],
    ["plain"],
    ["words"],
    ["note-1"],
    ["api--oval"],
    ["api", "oval"],
    ["api", "note-1", "api--oval"],
  ])
  func `anything selected at rest has the bar, its controls ready`(names: [String]) throws {
    let live = try Self.live(selecting: names)

    let controls = try #require(live.barControls)

    #expect(controls == SelectionBarControls(selection: live.session.selection, in: live.diagram))
    #expect(live.isBarEnabled)
  }

  @Test
  func `a group that wraps what it holds has the bar too`() throws {
    let live = try LiveDiagram(diagram: ArrangeStage.grouped(), measurer: MockTextMeasurer())
    let group = try #require(live.scene.shapes.first { $0.id.rawValue == "g" })
    try #require(!group.isResizable)

    try live.select([DropStage.identifier("g")])

    #expect(live.barControls != nil)
  }

  @Test
  func `nothing selected has no bar`() throws {
    let live = try Self.live(selecting: [])

    #expect(live.barControls == nil)
  }

  @Test
  func `while a text is edited in place the bar hides, and comes back when it ends`() throws {
    let live = try Self.live(selecting: ["api"])

    try live.beginTextEdit(of: DropStage.identifier("api"))
    let whileEditing = live.barControls
    live.textEdit(.cancelled)
    try ArrangeStage.select(["api"], in: live)

    #expect(whileEditing == nil)
    #expect(live.barControls != nil)
  }

  /// A gesture under way on `api`, selected: a drag, a resize by a handle, an arrow drawn from
  /// the dot, or a selection box from empty canvas.
  enum Gesture: CaseIterable, CustomTestStringConvertible {
    case drag
    case resize
    case link
    case selectionBox

    var testDescription: String {
      switch self {
      case .drag: "a drag"
      case .resize: "a resize"
      case .link: "an arrow drawn from the dot"
      case .selectionBox: "a selection box"
      }
    }

    /// Starts the gesture and leaves it under way.
    @MainActor
    func start(in live: LiveDiagram) throws {
      let middle = try DropStage.middle(of: "api", in: live)
      switch self {
      case .drag:
        live.pointer(.pressed(point: middle, slop: 3, extending: false))
        live.pointer(.moved(to: DropStage.moved(middle, by: 30, 40)))
      case .resize:
        let handle = try #require(live.scene.handles.first { $0.edge == .bottomRight })
        live.pointer(.pressed(point: handle.point, slop: 3, extending: false))
        live.pointer(.moved(to: DropStage.moved(handle.point, by: 30, 40)))
      case .link:
        let dot = try #require(live.scene.linkDot)
        live.pointer(.pressed(point: dot.centre(outBy: 18), slop: 3, extending: false))
        live.pointer(.moved(to: Point(x: 600, y: 500)))
      case .selectionBox:
        let empty = Point(x: 600, y: 600)
        live.pointer(.pressed(point: empty, slop: 3, extending: true))
        live.pointer(.moved(to: DropStage.moved(empty, by: 20, 20)))
      }
    }
  }

  @Test(arguments: Gesture.allCases)
  func `while a gesture is under way the bar stays, its controls dimmed`(gesture: Gesture) throws {
    let live = try Self.live(selecting: ["api"])
    try #require(live.isBarEnabled)

    try gesture.start(in: live)

    #expect(live.barControls != nil)
    #expect(!live.isBarEnabled)
  }

  // MARK: Connect from the bar

  /// The window's diagram over a real file with `api` selected and an arrow armed from it by
  /// the bar's Connect, at the zoom, from a canvas that reads the window.
  private static func armed(
    in stage: DropStage,
    zoom amount: CGFloat = 1,
  ) throws -> AttachedZoom {
    let live = stage.live
    let attached = try AttachedZoom(for: live)
    attached.canvas.magnification = amount
    try #require(attached.zoom.scale == Double(amount))
    try ArrangeStage.select(["api"], in: live)
    SelectionBarAction.connect.perform(in: live, zoom: attached.zoom)
    try #require(live.session.isLinkArmed)
    return attached
  }

  @Test(arguments: [0.5, 1, 2])
  func `armed, the line runs from the dot to each moved pointer, the target ringed, the bar hidden`(
    zoom: CGFloat,
  ) async throws {
    let stage = try await DropStage.open(SelectionStage.placed())
    let live = stage.live
    _ = try Self.armed(in: stage, zoom: zoom)
    let dot = try #require(live.scene.linkDot)
    let start = dot.centre(outBy: 18 / Double(zoom))
    let overPlain = try DropStage.middle(of: "plain", in: live)

    live.pointer(.moved(to: Point(x: 600, y: 500)))
    let first = live.scene.link
    live.pointer(.moved(to: overPlain))

    #expect(first == SceneLink(start: start, end: Point(x: 600, y: 500), target: nil))
    #expect(try live.scene.link == SceneLink(
      start: start,
      end: overPlain,
      target: DropStage.identifier("plain"),
    ))
    #expect(live.barControls == nil)
    #expect(live.isBusy)
    await stage.end()
  }

  @Test
  func `a press on another box saves one arrow, as a drag from the dot does, and selects it`(
  ) async throws {
    let dragged = try await DropStage.open(SelectionStage.placed())
    try await LiveDiagramConnectTests.connect("api", toBox: "plain", in: dragged.live)
    let draggedBytes = try dragged.saved()
    await dragged.end()

    let stage = try await DropStage.open(SelectionStage.placed())
    let live = stage.live
    _ = try Self.armed(in: stage)
    let overPlain = try DropStage.middle(of: "plain", in: live)
    live.pointer(.moved(to: overPlain))
    live.pointer(.pressed(point: overPlain, slop: 3, extending: false))
    live.pointer(.released(point: overPlain))

    #expect(stage.undoManager.steps == 1)
    #expect(try stage.saved() == draggedBytes)
    #expect(try live.session.selection == [DropStage.identifier("api--plain")])
    #expect(!live.session.isLinking)
    #expect(live.scene.link == nil)
    #expect(live.words(for: .undo) == "Connect")
    await stage.end()
  }

  /// How an armed arrow is called off: a press on empty canvas, a press on the box it starts
  /// at, or Escape.
  enum Calling: CaseIterable, CustomTestStringConvertible {
    case emptyCanvas
    case source
    case escape

    var testDescription: String {
      switch self {
      case .emptyCanvas: "a press on empty canvas"
      case .source: "a press on the box itself"
      case .escape: "Escape"
      }
    }
  }

  @Test(arguments: Calling.allCases)
  func `it is called off with nothing saved and the box still selected`(
    calling: Calling,
  ) async throws {
    let stage = try await DropStage.open(SelectionStage.placed())
    let live = stage.live
    _ = try Self.armed(in: stage)
    let bytes = try stage.saved()

    live.pointer(.moved(to: Point(x: 600, y: 600)))
    switch calling {
    case .emptyCanvas:
      live.pointer(.pressed(point: Point(x: 600, y: 600), slop: 3, extending: false))
      live.pointer(.released(point: Point(x: 600, y: 600)))
    case .source:
      let middle = try DropStage.middle(of: "api", in: live)
      live.pointer(.pressed(point: middle, slop: 3, extending: false))
      live.pointer(.moved(to: DropStage.moved(middle, by: 80, 90)))
      live.pointer(.released(point: DropStage.moved(middle, by: 80, 90)))
    case .escape:
      live.cancelLink()
    }

    #expect(stage.undoManager.steps == 0)
    #expect(try stage.saved() == bytes)
    #expect(!live.session.isLinking)
    #expect(live.scene.link == nil)
    #expect(try live.session.selection == [DropStage.identifier("api")])
    #expect(live.barControls != nil)
    #expect(live.isBarEnabled)
    #expect(!live.canUndo)
    await stage.end()
  }

  @Test
  func `while armed, undo and redo wait`() async throws {
    let stage = try await DropStage.open(SelectionStage.placed())
    let live = stage.live
    try ArrangeStage.select(["oval"], in: live)
    live.changeStatus(to: .new)
    try #require(live.canUndo)
    let changed = try stage.saved()
    _ = try Self.armed(in: stage)

    live.undo()

    #expect(try stage.saved() == changed)
    #expect(live.session.isLinkArmed)
    #expect(live.history.undoName == .changeStatus)
    await stage.end()
  }

  @Test(arguments: [["api", "oval"], ["api--oval"], ["note-1"]])
  func `the bar's Connect arms nothing unless one shape is selected`(
    names: [String],
  ) throws {
    let live = try Self.live(selecting: names)
    let attached = try AttachedZoom(for: live)

    SelectionBarAction.connect.perform(in: live, zoom: attached.zoom)

    #expect(!live.session.isLinking)
  }
}
