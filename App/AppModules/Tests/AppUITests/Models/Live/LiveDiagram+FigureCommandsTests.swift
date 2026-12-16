import CanvasView
import CoreDiagram
import CoreGeometry
import Testing
@testable import AppUI

/// The Edit, Arrange, Insert and View commands with figures selected: each is offered when it
/// would do something to a figure, and a shape with a figure is never treated as a shape alone.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramFigureCommandsTests {
  /// Boxes `a`, `b` and `c` in a row, `a` joined to `b`, and figures `f1`, `f2` and `f3`
  /// below them, unevenly spaced, every one placed by a person.
  private static func open() async throws -> DropStage {
    try await DropStage.open(DropStage.diagram(placed: true).applying([
      .addFigure(MermaidSample.figure("f1", at: Point(x: 0, y: 200))),
      .addFigure(MermaidSample.figure("f2", at: Point(x: 300, y: 260))),
      .addFigure(MermaidSample.figure("f3", at: Point(x: 900, y: 320))),
    ]))
  }

  @Test
  func `with a figure selected, Delete, Cut and Copy are offered, and Paste after a copy`(
  ) async throws {
    let stage = try await Self.open()
    let live = stage.live
    try ArrangeStage.select(["f1"], in: live)

    #expect(live.canPerform(.delete))
    #expect(live.canPerform(.cut))
    #expect(live.canPerform(.copy))
    live.perform(.copy)
    #expect(live.canPerform(.paste))
    await stage.end()
  }

  @Test
  func `the Select All command is offered for a diagram of only figures, and takes them`(
  ) async throws {
    let figure = try MermaidSample.figure("only")
    let stage = try await DropStage.open(Diagram(
      title: "Figures",
      direction: .down,
      shapes: [],
      connectors: [],
      notes: [],
      figures: [figure],
    ))
    let live = stage.live

    #expect(live.canPerform(.selectAll))
    live.perform(.selectAll)
    #expect(live.session.selection == [figure.id])
    await stage.end()
  }

  @Test
  func `a figure can be brought in front of the other figures, and not sent further back`(
  ) async throws {
    let stage = try await Self.open()
    let live = stage.live
    try ArrangeStage.select(["f1"], in: live)

    #expect(ArrangeItem.bringToFront.isEnabled(in: live))
    #expect(!ArrangeItem.sendToBack.isEnabled(in: live))
    await stage.end()
  }

  @Test
  func `figures line up from two and space out from three`() async throws {
    let stage = try await Self.open()
    let live = stage.live

    try ArrangeStage.select(["f1"], in: live)
    #expect(!ArrangeItem.align(.left).isEnabled(in: live))
    try ArrangeStage.select(["f1", "f2"], in: live)
    #expect(ArrangeItem.align(.top).isEnabled(in: live))
    #expect(!ArrangeItem.distribute(.horizontal).isEnabled(in: live))
    try ArrangeStage.select(["f1", "f2", "f3"], in: live)
    #expect(ArrangeItem.distribute(.horizontal).isEnabled(in: live))
    await stage.end()
  }

  @Test
  func `neither Tidy Up, Group nor Ungroup is offered for figures alone`() async throws {
    let stage = try await Self.open()
    let live = stage.live
    try ArrangeStage.select(["f1", "f2"], in: live)

    #expect(!ArrangeItem.tidyUp.isEnabled(in: live))
    #expect(!ArrangeItem.group.isEnabled(in: live))
    #expect(!ArrangeItem.ungroup.isEnabled(in: live))
    await stage.end()
  }

  @Test
  func `the Zoom to Selection command is offered for a selected figure`() async throws {
    let stage = try await Self.open()
    let live = stage.live
    try ArrangeStage.select(["f2"], in: live)

    let selection = live.scene.selectionBounds
    #expect(ZoomCommand.zoomToSelection.isEnabled(zoom: CanvasZoom(), selection: selection))
    await stage.end()
  }

  @Test
  func `a box with a figure is not connected, given another kind or armed from`(
  ) async throws {
    let stage = try await Self.open()
    let live = stage.live
    let before = live.diagram
    try ArrangeStage.select(["a", "f1"], in: live)

    #expect(!live.canConnect)
    live.changeKind(to: .ellipse)
    live.armLink(slop: 3)

    #expect(live.diagram == before)
    #expect(!live.session.isLinkArmed)
    await stage.end()
  }

  @Test
  func `a note added with a box and a figure selected is pinned to nothing`() async throws {
    let stage = try await Self.open()
    let live = stage.live
    try ArrangeStage.select(["a", "f1"], in: live)

    live.insertNote(visibleArea: nil)

    let note = try #require(live.diagram.notes.first)
    #expect(note.pinnedTo == nil)
    await stage.end()
  }
}
