import CoreBehaviour
import CoreDiagram
import CoreGeometry
import Testing
@testable import AppUI

/// A change from outside that comes while the person draws an arrow, holds one armed, or edits
/// a text in place is not handed to the window.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct LiveDiagramRevealingBusyTests {
  /// What the person may be doing with an arrow when a reload comes: drawing one from a box's
  /// dot, the button still down, or holding one armed from the selection bar.
  nonisolated static let linking: [(String, @MainActor @Sendable (LiveDiagram) throws -> Void)] = [
    ("an arrow drawn from a dot", { live in
      let middle = try DropStage.middle(of: "b", in: live)
      live.pointer(.pressed(point: middle, slop: 3, extending: false))
      live.pointer(.released(point: middle))
      let dot = try #require(live.scene.linkDot)
      live.pointer(.pressed(point: dot.centre(outBy: 18), slop: 3, extending: false))
      live.pointer(.moved(to: Point(x: 300, y: 300)))
      try #require(live.session.isLinking)
    }),
    ("an arrow armed from the bar", { live in
      try live.select([ItemIdentifier(validating: "b")])
      live.armLink(slop: 3)
      try #require(live.session.isLinkArmed)
    }),
  ]

  @Test(arguments: linking)
  func `a reload while an arrow is drawn or armed is not handed over`(
    name _: String,
    begin: @MainActor @Sendable (LiveDiagram) throws -> Void,
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try begin(live)
    try #require(live.isBusy)

    try stage.reload(live.diagram.applying([.setTitle("Saved elsewhere")]))

    #expect(live.outsideChange == nil)
    await stage.end()
  }

  @Test(arguments: LiveDiagramRevealingTests.quiet)
  func `a reload that adds nothing while a text is edited in place is not handed over`(
    name _: String,
    edits: @Sendable () throws -> [DiagramEdit],
  ) async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    try live.beginTextEdit(of: ItemIdentifier(validating: "b"))
    try #require(live.isBusy)

    try stage.reload(live.diagram.applying(edits()))

    #expect(live.outsideChange == nil)
    await stage.end()
  }
}
