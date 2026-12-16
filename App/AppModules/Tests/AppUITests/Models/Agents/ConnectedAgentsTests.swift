import AgentPresence
import Foundation
import Observation
import Testing
@testable import AppUI

/// The app's one list of connected agents: fed by the listener and the clock, read by each
/// window for its own file, and observed the way SwiftUI observes it.
@Suite(.timeLimit(.minutes(1)))
@MainActor
struct ConnectedAgentsTests {
  private let listener = MockPresenceListener()
  private let clock = ManualClock()
  private let processes = MockProcessChecker()
  private let shop = URL(fileURLWithPath: "/nonexistent/diagrams/shop.diagram")

  private func makeAgents() -> ConnectedAgents {
    ConnectedAgents(listener: listener, clock: clock, processes: processes)
  }

  /// Runs the change and returns once the window's summary, read as SwiftUI reads it, is told
  /// it changed.
  private func awaitChange(
    of agents: ConnectedAgents,
    forFile fileURL: URL?,
    by change: () -> Void,
  ) async {
    await withCheckedContinuation { continuation in
      withObservationTracking {
        _ = agents.summary(forFile: fileURL)
      } onChange: {
        continuation.resume()
      }
      change()
    }
  }

  @Test
  func `a window sees only the agents that have its file open, an untitled one none`() throws {
    let agents = makeAgents()
    try agents.hear(PresenceSample.message(id: "a", name: "Claude Code"))
    try agents.hear(PresenceSample.message(
      id: "b",
      name: "Codex",
      diagrams: [PresenceSample.fingerprint("plan")],
    ))

    #expect(agents.summary(forFile: shop).names == ["Claude Code"])
    #expect(agents.summary(forFile: nil) == AgentsSummary(agents: []))
  }

  @Test
  func `the app's fingerprint of a file matches the tool's through /tmp, /private/tmp and a link`(
  ) throws {
    let folder = "/tmp/agents-\(UUID().uuidString)"
    let manager = FileManager.default
    try manager.createDirectory(atPath: folder + "/real", withIntermediateDirectories: true)
    defer {
      try? manager.removeItem(atPath: folder)
    }
    try manager.createSymbolicLink(atPath: folder + "/link", withDestinationPath: folder + "/real")
    try Data("{}".utf8).write(to: URL(fileURLWithPath: folder + "/real/shop.diagram"))
    let toolSees = DiagramFingerprint(fileURL: URL(fileURLWithPath: "/private" + folder
        + "/real/shop.diagram"))
    let agents = makeAgents()
    try agents.hear(PresenceSample.message(diagrams: [toolSees]))

    for path in [
      folder + "/real/shop.diagram",
      "/private" + folder + "/real/shop.diagram",
      folder + "/link/shop.diagram",
    ] {
      #expect(
        agents.summary(forFile: URL(fileURLWithPath: path)).names == ["Claude Code"],
        "\(path)",
      )
    }
  }

  @Test
  func `the summary is observed to change when an agent connects and when it leaves`(
  ) async throws {
    let agents = makeAgents()
    let here = try PresenceSample.message()
    let leaving = try PresenceSample.message(kind: .leaving)
    #expect(!agents.summary(forFile: shop).isConnected)

    await awaitChange(of: agents, forFile: shop) {
      agents.hear(here)
    }
    #expect(agents.summary(forFile: shop).label == "Claude Code is connected")

    await awaitChange(of: agents, forFile: shop) {
      agents.hear(leaving)
    }
    #expect(agents.summary(forFile: shop).label == "No agents connected")
  }

  @Test
  func `once started it hears the listener's notes`() async throws {
    let agents = makeAgents()
    let message = try PresenceSample.message()

    await awaitChange(of: agents, forFile: shop) {
      agents.start()
      listener.send(message)
    }

    #expect(agents.summary(forFile: shop).names == ["Claude Code"])
  }

  @Test
  func `once started an agent whose process has gone is removed within a second`(
  ) async throws {
    let agents = makeAgents()
    try agents.hear(PresenceSample.message(processIdentifier: 7))
    agents.start()
    await clock.waitForSleeper()

    await awaitChange(of: agents, forFile: shop) {
      processes.gone = [7]
      clock.advance(by: .seconds(1))
    }

    #expect(!agents.summary(forFile: shop).isConnected)
  }

  @Test
  func `once started an agent silent for 12 seconds is removed`() async throws {
    let agents = makeAgents()
    try agents.hear(PresenceSample.message())
    agents.start()
    await clock.waitForSleeper()

    await awaitChange(of: agents, forFile: shop) {
      clock.advance(by: .seconds(12))
    }

    #expect(!agents.summary(forFile: shop).isConnected)
  }

  @Test
  func `a window's rows say what each agent does on its file, by the window's titles`(
  ) throws {
    let agents = makeAgents()
    try agents.hear(PresenceSample.working(PresenceSample.activity(
      tool: "add_nodes",
      items: ["refunds", "returns"],
    )))
    let titles = ["refunds": "Refunds", "returns": "Returns"]

    let summary = agents.summary(forFile: shop) { identifier in
      titles[identifier]
    }

    #expect(summary.rows == [
      AgentsSummaryRow(name: "Claude Code", status: "Adding Refunds and Returns"),
    ])
    #expect(agents.summary(forFile: shop).rows.first?.status == "Adding boxes")
  }

  @Test
  func `once started the last activity is observed to end 3 seconds after its idle note`(
  ) async throws {
    let agents = makeAgents()
    try agents.hear(PresenceSample.working(PresenceSample.activity(tool: "get_diagram")))
    try agents.hear(PresenceSample.message(kind: .idle))
    agents.start()
    await clock.waitForSleeper()
    #expect(agents.summary(forFile: shop).rows.first?.status == "Reading the diagram")

    await awaitChange(of: agents, forFile: shop) {
      clock.advance(by: .seconds(3))
    }

    #expect(agents.summary(forFile: shop).rows.first?.status == "Idle")
    #expect(agents.summary(forFile: shop).isConnected)
  }
}
