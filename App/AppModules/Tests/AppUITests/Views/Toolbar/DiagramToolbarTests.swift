import AppKit
import CanvasView
import CoreDiagram
import CoreGeometry
import Foundation
import SwiftUI
import Testing
@testable import AppUI

/// The toolbar's content hosted in a window that is never shown, over a window's diagram that
/// follows a file: what its buttons report follows the model with no refresh.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct DiagramToolbarTests {
  /// A plain view carrying the toolbar for the window's diagram.
  private static func hosted(_ live: LiveDiagram) -> HostedWindow {
    HostedWindow(
      Color.clear.toolbar {
        DiagramToolbar(live: live, zoom: CanvasZoom(), addBox: AddBoxPopover())
      },
    )
  }

  @Test
  func `a saved drop changes Undo's tooltip in the bar with no refresh`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let live = stage.live
    let hosted = Self.hosted(live)
    let undo = try #require(hosted.item(labelled: "Undo"))
    try #require(undo.toolTip == "Undo")

    try LiveDiagramUndoTests.drop("a", by: Point(x: 30, y: 0), in: live)
    hosted.layout()

    #expect(hosted.item(labelled: "Undo")?.toolTip == "Undo Move")
    LiveDiagramUndoTests.undo(live)
    hosted.layout()
    #expect(hosted.item(labelled: "Undo")?.toolTip == "Undo")
    #expect(hosted.item(labelled: "Redo")?.toolTip == "Redo Move")
    await stage.end()
  }

  @Test
  func `the agents button's tooltip follows an agent connecting, with no refresh`() throws {
    let file = URL(fileURLWithPath: "/nonexistent/diagrams/shop.diagram")
    let agents = ConnectedAgents(
      listener: MockPresenceListener(),
      clock: ManualClock(),
      processes: MockProcessChecker(),
    )
    let hosted = HostedWindow(
      Color.clear.toolbar {
        DiagramToolbar(
          live: LiveDiagram(diagram: Diagram(title: "Empty", direction: .down)),
          zoom: CanvasZoom(),
          addBox: AddBoxPopover(),
          agents: agents,
          fileURL: file,
        )
      },
    )
    try #require(hosted.item(labelled: "Agents")?.toolTip == "No agents connected")

    try agents.hear(PresenceSample.message())
    hosted.layout()

    #expect(hosted.item(labelled: "Agents")?.toolTip == "Claude Code is connected")
  }

  @Test
  func `the content's items are the two groups in order`() async throws {
    let stage = try await DropStage.open(DropStage.diagram(placed: true))
    let hosted = Self.hosted(stage.live)

    #expect(hosted.items.map(\.label) == [
      "Box",
      "Shape",
      "Text",
      "Note",
      "Connect",
      "Undo",
      "Redo",
      "Agents",
    ])
    await stage.end()
  }
}
