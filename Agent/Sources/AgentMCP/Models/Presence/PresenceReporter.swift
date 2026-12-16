import AgentPresence
import Foundation
import MCP

/// Tells the app, through live notes, that this tool's agent is here, which diagrams it has
/// open and what it is doing: `here` on connecting, every five seconds and whenever its open
/// diagrams change; `working` when a call on a diagram starts and `idle` when it ends;
/// `leaving` when the server's input ends. Display only: a note never fails or holds up a
/// call, and nothing is sent before the agent connects or after it leaves.
actor PresenceReporter {
  /// How often a connected tool says it is still here.
  static let heartbeat = Duration.seconds(5)

  /// The name shown when the client gives none.
  static let fallbackName = "An agent"

  private let sender: any PresenceSending
  private let clock: any Clock<Duration>
  private let identifier: String
  private let processIdentifier: Int32
  private var agent: PresenceAgent?
  private var sequence = 0
  private var openDiagrams: [DiagramFingerprint] = []
  private var beating: Task<Void, Never>?
  private var hasLeft = false

  init(
    sender: any PresenceSending,
    clock: any Clock<Duration> = ContinuousClock(),
    identifier: String = UUID().uuidString,
    processIdentifier: Int32 = ProcessInfo.processInfo.processIdentifier,
  ) {
    self.sender = sender
    self.clock = clock
    self.identifier = String(identifier.prefix(PresenceAgent.maximumIdentifierLength))
    self.processIdentifier = processIdentifier
  }

  /// The client connected: names the agent by the client's title, else its name, says
  /// `here` and starts the heartbeat.
  func connect(_ client: Client.Info) {
    guard agent == nil, !hasLeft else {
      return
    }

    let named = [client.title, client.name]
      .compactMap { name in
        name?.trimmingCharacters(in: .whitespacesAndNewlines)
      }
      .first { name in
        !name.isEmpty
      } ?? Self.fallbackName
    agent = PresenceAgent(
      id: identifier,
      name: String(named.prefix(PresenceAgent.maximumNameLength)),
      processIdentifier: processIdentifier,
    )
    send(.here)

    let clock = clock
    beating = Task { [weak self] in
      while true {
        do {
          try await clock.sleep(for: Self.heartbeat)
        } catch {
          return
        }
        guard let self else {
          return
        }

        await send(.here)
      }
    }
  }

  /// A call is about to run: when it works on a diagram, says `working`.
  func begin(_ call: PresenceCall) {
    guard case let .working(file) = call.effect else {
      return
    }

    let items = call.items
      .filter { item in
        !item.isEmpty && item.count <= PresenceActivity.maximumItemLength
      }
      .prefix(PresenceActivity.maximumItemCount)
    let activity = PresenceActivity(
      diagram: DiagramFingerprint(fileURL: file),
      tool: String(call.tool.prefix(PresenceActivity.maximumToolLength)),
      items: Array(items),
    )
    if let activity {
      send(.working, activity: activity)
    }
  }

  /// A call has ended, done or not: says `idle` after a call that worked on a diagram, and
  /// `here` when a successful open or close changed the open diagrams.
  func end(
    _ call: PresenceCall,
    succeeded: Bool,
  ) {
    switch call.effect {
    case .working:
      send(.idle)
    case let .opening(file) where succeeded:
      let diagram = DiagramFingerprint(fileURL: file)
      guard !openDiagrams.contains(diagram) else {
        return
      }

      openDiagrams.append(diagram)
      send(.here)
    case let .closing(file) where succeeded:
      let diagram = DiagramFingerprint(fileURL: file)
      guard openDiagrams.contains(diagram) else {
        return
      }

      openDiagrams.removeAll { open in
        open == diagram
      }
      send(.here)
    default:
      return
    }
  }

  /// The server's input ended: stops the heartbeat and says `leaving`, the last note.
  func leave() {
    beating?.cancel()
    beating = nil
    send(.leaving)
    hasLeft = true
  }

  private func send(
    _ kind: PresenceMessage.Kind,
    activity: PresenceActivity? = nil,
  ) {
    guard let agent, !hasLeft else {
      return
    }

    sequence += 1
    let message = PresenceMessage(
      agent: agent,
      sequence: sequence,
      kind: kind,
      diagrams: Array(openDiagrams.suffix(PresenceMessage.maximumDiagramCount)),
      activity: activity,
    )
    if let message {
      sender.send(message)
    }
  }
}
