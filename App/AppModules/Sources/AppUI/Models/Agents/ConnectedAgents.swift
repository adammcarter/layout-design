import AgentPresence
import CanvasRender
import CoreDiagram
import Foundation
import Observation

/// The app's one list of connected agents, for every window: once started it hears each note
/// from the listener and, every second, removes agents gone silent or whose process has gone,
/// following `AgentRoster`'s rules. Each window reads its own file's agents from it.
@MainActor
@Observable
final class ConnectedAgents {
  /// How often silent and gone agents are removed.
  static let sweepInterval = Duration.seconds(1)

  /// The agents heard from.
  private(set) var roster = AgentRoster()

  @ObservationIgnored
  private let listener: any PresenceListening

  @ObservationIgnored
  private let clock: any Clock<Duration>

  @ObservationIgnored
  private let processes: any ProcessChecking

  /// The time since the list was made, by its clock.
  @ObservationIgnored
  private let elapsed: @MainActor () -> Duration

  @ObservationIgnored
  private var running: [Task<Void, Never>] = []

  /// A list that hears the listener, keeps time by the clock and asks the processes.
  init(
    listener: any PresenceListening,
    clock: any Clock<Duration> = ContinuousClock(),
    processes: any ProcessChecking = KernelProcessChecker(),
  ) {
    self.listener = listener
    self.clock = clock
    self.processes = processes
    elapsed = Self.stopwatch(clock)
  }

  /// Starts listening and sweeping, once; later calls do nothing.
  func start() {
    guard running.isEmpty else {
      return
    }

    running = [
      Task {
        await self.listen()
      },
      Task {
        await self.sweepEverySecond()
      },
    ]
  }

  /// Takes in a note heard now.
  func hear(_ message: PresenceMessage) {
    roster.hear(message, at: elapsed())
  }

  /// The agents connected to the file's diagram, an item an agent names shown by the title
  /// the lookup gives for its id; none for a document never saved.
  func summary(
    forFile fileURL: URL?,
    titles: (String) -> String? = { _ in nil },
  ) -> AgentsSummary {
    guard let fileURL else {
      return AgentsSummary(agents: [])
    }

    let diagram = DiagramFingerprint(fileURL: fileURL)
    return AgentsSummary(
      agents: roster.agents(showing: diagram),
      showing: diagram,
      titles: titles,
    )
  }

  /// The flags of the agents working on the file's diagram, on the items of the diagram it
  /// holds; none for a document never saved.
  func flags(
    forFile fileURL: URL?,
    in diagram: Diagram,
  ) -> [AgentFlag] {
    guard let fileURL else {
      return []
    }

    return roster.flags(showing: DiagramFingerprint(fileURL: fileURL), in: diagram)
  }

  /// The agent known to have made the change of each of the items of the file's diagram, as a
  /// change lands now (`AgentRoster.owners`); none for a document never saved.
  func owners(
    of items: Set<ItemIdentifier>,
    forFile fileURL: URL?,
    in diagram: Diagram,
  ) -> [ItemIdentifier: ChangeOwner] {
    guard let fileURL else {
      return [:]
    }

    return roster.owners(
      of: items,
      showing: DiagramFingerprint(fileURL: fileURL),
      in: diagram,
      at: elapsed(),
    )
  }

  private func listen() async {
    for await message in listener.messages() {
      hear(message)
    }
  }

  private func sweepEverySecond() async {
    while !Task.isCancelled {
      do {
        try await clock.sleep(for: Self.sweepInterval)
      } catch {
        return
      }

      sweep()
    }
  }

  /// Removes silent and gone agents and lapsed activities, changing the list only when one
  /// goes.
  private func sweep() {
    var next = roster
    next.sweep(at: elapsed()) { processIdentifier in
      processes.isAlive(processIdentifier)
    }
    if next != roster {
      roster = next
    }
  }

  private static func stopwatch(_ clock: some Clock<Duration>) -> @MainActor () -> Duration {
    let start = clock.now
    return {
      start.duration(to: clock.now)
    }
  }
}
