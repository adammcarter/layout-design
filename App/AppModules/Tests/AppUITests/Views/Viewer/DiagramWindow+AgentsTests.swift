import CoreDiagram
import Foundation
import SwiftUI
import Testing
@testable import AppUI

/// A document window's agents button, given the app's list through the environment as the
/// scene gives it, follows an agent connecting to the window's file with no refresh.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct DiagramWindowAgentsTests {
  @Test
  func `the window's agents button follows an agent connecting to its file`() throws {
    let file = URL(fileURLWithPath: "/nonexistent/diagrams/shop.diagram")
    let agents = ConnectedAgents(
      listener: MockPresenceListener(),
      clock: ManualClock(),
      processes: MockProcessChecker(),
    )
    let hosted = HostedWindow(
      DiagramWindow(
        document: DiagramDocument(diagram: Diagram(title: "Empty", direction: .down)),
        isEditable: true,
        fileURL: file,
      )
      .environment(\.connectedAgents, agents),
    )
    try #require(hosted.item(labelled: "Agents")?.toolTip == "No agents connected")

    try agents.hear(PresenceSample.message())
    hosted.layout()

    #expect(hosted.item(labelled: "Agents")?.toolTip == "Claude Code is connected")

    try agents.hear(PresenceSample.message(kind: .leaving))
    hosted.layout()

    #expect(hosted.item(labelled: "Agents")?.toolTip == "No agents connected")
  }
}
