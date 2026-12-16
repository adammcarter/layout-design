import CanvasView
import CoreBehaviour
import CoreDiagram
import CoreGeometry
import CorePresets
import DiagramFiles
import Foundation
import Testing
@testable import AppUI

@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramConnectTests {
  /// Selects the named box with a click on its middle, presses its dot's centre, 18 points out
  /// at actual size, and moves to the point, without letting go.
  private static func link(
    from name: String,
    to point: Point,
    in live: LiveDiagram,
  ) throws {
    let middle = try DropStage.middle(of: name, in: live)
    live.pointer(.pressed(point: middle, slop: 3, extending: false))
    live.pointer(.released(point: middle))
    let dot = try #require(live.scene.linkDot)
    live.pointer(.pressed(point: dot.centre(outBy: 18), slop: 3, extending: false))
    live.pointer(.moved(to: point))
  }

  /// The link above let go over the point.
  static func connect(
    _ name: String,
    to point: Point,
    in live: LiveDiagram,
  ) async throws {
    try link(from: name, to: point, in: live)
    live.pointer(.released(point: point))
  }

  /// The link above let go over the middle of the other named box.
  static func connect(
    _ name: String,
    toBox other: String,
    in live: LiveDiagram,
  ) async throws {
    try await connect(name, to: DropStage.middle(of: other, in: live), in: live)
  }

  /// The plain arrow from the one box to the other, with the id.
  private static func plain(
    _ id: String,
    from: String,
    to: String,
  ) throws -> DiagramConnector {
    try ConnectorPreset.plain.makeConnector(
      id: DropStage.identifier(id),
      from: DropStage.identifier(from),
      to: DropStage.identifier(to),
      label: "",
      subtitle: "",
    )
  }

  /// The boxes waiting to be arranged, with a note on `a` that has no place either.
  private static func unplacedWithNote() throws -> Diagram {
    try DropStage.diagram(placed: false).applying([
      .addNote(
        DiagramNote(
          id: DropStage.identifier("note-1"),
          text: "Keeps beside a",
          pinnedTo: DropStage.identifier("a"),
          position: nil,
        ),
      ),
    ])
  }

  @Test
  func `a release over another box saves one plain arrow in one call, selected, and reopened`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live

    let saved = try await stage.edits {
      try await Self.connect("b", toBox: "c", in: live)
    }

    let arrow = try Self.plain("b--c", from: "b", to: "c")
    #expect(saved.count == 1)
    #expect(saved.first?.connectors.last == arrow)
    #expect(live.diagram.connectors.last == arrow)
    #expect(try live.session.selection == [DropStage.identifier("b--c")])
    #expect(live.scene.connectors.last?.isSelected == true)
    #expect(live.scene.link == nil)
    let reopened = try stage.reread()
    #expect(reopened.connectors.last == arrow)
    let drawn = DiagramScene(diagram: reopened, measurer: MockTextMeasurer())
    let id = try DropStage.identifier("b--c")
    #expect(drawn.connectors.contains { $0.id == id })
    await stage.end()
  }

  @Test
  func `while linking the window shows the line and the target's ring, and saves nothing`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let bounds = live.scene.bounds
    let frames = DropStage.frames(in: live.scene)

    let saved = try await stage.edits {
      let over = try DropStage.middle(of: "c", in: live)
      try Self.link(from: "b", to: over, in: live)
      #expect(live.scene.link?.end == over)
      #expect(try live.scene.link?.target == DropStage.identifier("c"))
      #expect(live.scene.bounds == bounds)
      #expect(DropStage.frames(in: live.scene) == frames)
    }

    #expect(saved.isEmpty)
    await stage.end()
  }

  @Test
  func `on a diagram never dragged, connecting moves no box and no note`() async throws {
    let stage = try await DropStage.open(Self.unplacedWithNote())
    let live = stage.live
    let before = live.scene
    try #require(before.notes.count == 1)

    try await Self.connect("b", toBox: "c", in: live)

    #expect(live.diagram.connectors.count == 2)
    #expect(DropStage.frames(in: live.scene) == DropStage.frames(in: before))
    #expect(live.scene.notes.map(\.frame) == before.notes.map(\.frame))
    await stage.end()
  }

  @Test
  func `a second arrow between the same two boxes gets the next id`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live

    try await Self.connect("b", toBox: "c", in: live)
    try await Self.connect("b", toBox: "c", in: live)

    #expect(live.diagram.connectors.map(\.id.rawValue) == ["a--b", "b--c", "b--c-2"])
    await stage.end()
  }

  @Test(arguments: [Point(x: 300, y: 200), Point(x: -900, y: -900)])
  func `a release over empty canvas or outside the drawing adds nothing and keeps the box selected`(
    point: Point,
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live

    let saved = try await stage.edits {
      try await Self.connect("b", to: point, in: live)
    }

    #expect(saved.isEmpty)
    #expect(live.diagram.connectors.map(\.id.rawValue) == ["a--b"])
    #expect(!live.canUndo)
    #expect(try live.session.selection == [DropStage.identifier("b")])
    #expect(try live.scene.linkDot?.shape == DropStage.identifier("b"))
    await stage.end()
  }

  @Test
  func `an arrow to a box a new document no longer has adds nothing and records nothing`(
  ) async throws {
    let inFile = try DropStage.diagram(placed: true)
    let stage = try await DropStage.open(inFile)
    let live = stage.live
    let over = try DropStage.middle(of: "c", in: live)
    try Self.link(from: "b", to: over, in: live)
    let withoutC = try inFile.applying([.remove(DropStage.identifier("c"))])
    try stage.reload(withoutC)

    live.pointer(.released(point: over))

    #expect(try stage.reread() == withoutC)
    #expect(live.diagram == withoutC)
    #expect(live.history.undoNames == [.outsideChange])
    #expect(!live.session.isLinking)
    await stage.end()
  }

  @Test
  func `undo Connect gives the bytes before, redo the same arrow, and older steps still undo`(
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let original = try stage.saved()
    try LiveDiagramUndoTests.drop("a", by: Point(x: 0, y: 60), in: live)
    let moved = try stage.saved()
    try await Self.connect("b", toBox: "c", in: live)
    let connected = try stage.saved()
    #expect(live.words(for: .undo) == "Connect")

    LiveDiagramUndoTests.undo(live)
    #expect(try stage.saved() == moved)
    #expect(live.words(for: .redo) == "Connect")
    #expect(live.words(for: .undo) == "Move")

    LiveDiagramUndoTests.redo(live)
    #expect(try stage.saved() == connected)
    #expect(try live.diagram.connectors.last == Self.plain("b--c", from: "b", to: "c"))
    #expect(live.words(for: .undo) == "Connect")

    LiveDiagramUndoTests.undo(live)
    LiveDiagramUndoTests.undo(live)
    #expect(try stage.saved() == original)
    #expect(!live.canUndo)
    await stage.end()
  }

  /// What each kind of step does through the window: a drag of `a`, a resize of `a` by its
  /// bottom-right handle, an arrow from `b` to `c`, a new title typed for `a`, `a`
  /// deleted, `a` and `b` copied and pasted, or `a` cut.
  private static func take(
    _ name: CanvasHistory.StepName,
    in live: LiveDiagram,
  ) async throws {
    switch name {
    case .move:
      try LiveDiagramUndoTests.drop("a", by: Point(x: 30, y: 50), in: live)
    case .resize:
      let middle = try DropStage.middle(of: "a", in: live)
      live.pointer(.pressed(point: middle, slop: 3, extending: false))
      live.pointer(.released(point: middle))
      let handle = try #require(live.scene.handles.first { $0.edge == .bottomRight })
      live.pointer(.pressed(point: handle.point, slop: 3, extending: false))
      let end = DropStage.moved(handle.point, by: 40, 20)
      live.pointer(.moved(to: end))
      live.pointer(.released(point: end))
    case .connect:
      try await connect("b", toBox: "c", in: live)
    case .typing:
      let middle = try DropStage.middle(of: "a", in: live)
      live.pointer(.pressed(point: middle, slop: 3, extending: false))
      live.pointer(.released(point: middle))
      live.pointer(.doubleClicked(point: middle, slop: 3))
      live.textEdit(.ended(text: "Typed"))
    case .delete:
      let middle = try DropStage.middle(of: "a", in: live)
      live.pointer(.pressed(point: middle, slop: 3, extending: false))
      live.pointer(.released(point: middle))
      live.delete()
    case .paste:
      try LiveDiagramDeleteTests.select(["a", "b"], in: live)
      live.copy()
      live.paste()
    case .cut:
      try LiveDiagramDeleteTests.select(["a"], in: live)
      live.cut()
    case .insert:
      live.insert(.service, visibleArea: nil)
      live.textEdit(.cancelled)
    case .bringToFront, .sendToBack, .align, .distribute, .tidyUp, .group, .ungroup, .changeKind,
         .changeStatus:
      try await SelectionStage.take(name, in: live)
    case .outsideChange:
      Issue.record("An outside change is not a step the window takes")
    }
  }

  @Test(
    arguments: [
      CanvasHistory.StepName.move,
      .resize,
      .connect,
      .typing,
      .delete,
      .paste,
      .cut,
      .insert,
      .bringToFront,
      .sendToBack,
      .align,
      .distribute,
      .group,
      .changeKind,
      .changeStatus,
    ],
  )
  func `redo gives exactly the bytes the step saved, for a move, a resize and a connect`(
    name: CanvasHistory.StepName,
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: false))
    let live = stage.live
    let before = try stage.saved()
    try await Self.take(name, in: live)
    let after = try stage.saved()
    #expect(after != before)
    #expect(live.history.undoName == name)

    LiveDiagramUndoTests.undo(live)
    #expect(try stage.saved() == before)
    LiveDiagramUndoTests.redo(live)

    #expect(try stage.saved() == after)
    #expect(live.history.undoName == name)
    await stage.end()
  }

  @Test
  func `undo and redo wait while an arrow is being drawn`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try LiveDiagramUndoTests.drop("a", by: Point(x: 0, y: 60), in: live)
    try LiveDiagramUndoTests.drop("c", by: Point(x: 0, y: 60), in: live)
    LiveDiagramUndoTests.undo(live)
    let current = try stage.saved()
    try Self.link(from: "b", to: Point(x: 300, y: 300), in: live)

    live.undo()
    let afterUndo = try stage.saved()
    live.redo()

    #expect(afterUndo == current)
    #expect(try stage.saved() == current)
    #expect(live.history.undoName == .move)
    #expect(live.history.redoName == .move)
    #expect(live.session.isLinking)
    await stage.end()
  }
}
