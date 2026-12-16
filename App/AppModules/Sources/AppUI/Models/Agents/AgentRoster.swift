import AgentPresence
import CanvasRender
import CoreDiagram

/// The agents the app hears from, in the order they connected, and the rules that keep the
/// list: a note adds or refreshes its agent, leaving removes it, so do 12 seconds of silence and
/// a gone process, and past 20 agents the one silent longest goes. `working` gives an agent its
/// activity and `idle` ends it; what it did stays shown for `AgentActivity.lingering`. A note
/// is display data only: nothing here touches a diagram, a file or a setting.
struct AgentRoster: Equatable, Sendable {
  /// How long an agent may go unheard before it is removed.
  static let silenceLimit = Duration.seconds(12)

  /// The most agents kept.
  static let maximumCount = 20

  /// The agents, in the order they connected.
  private(set) var agents: [ConnectedAgent] = []

  /// Takes in a note heard at the time.
  mutating func hear(
    _ message: PresenceMessage,
    at time: Duration,
  ) {
    let index = agents.firstIndex { $0.id == message.agent.id }
    if message.kind == .leaving {
      if let index {
        agents.remove(at: index)
      }
      return
    }

    let previous = index.flatMap { agents[$0].activity }
    let agent = ConnectedAgent(
      message: message,
      lastHeard: time,
      activity: Self.activity(after: previous, hearing: message, at: time),
      color: index.map { agents[$0].color } ?? nextColor,
    )
    if let index {
      agents[index] = agent
      return
    }

    agents.append(agent)
    if agents.count > Self.maximumCount,
       let oldest = agents.indices.min(by: { agents[$0].lastHeard < agents[$1].lastHeard })
    {
      agents.remove(at: oldest)
    }
  }

  /// Removes the agents unheard for the silence limit at the time, and those whose process has
  /// gone, and clears each activity that ended the lingering time before.
  mutating func sweep(
    at time: Duration,
    isAlive: (Int32) -> Bool,
  ) {
    agents.removeAll { agent in
      time - agent.lastHeard >= Self.silenceLimit || !isAlive(agent.processIdentifier)
    }
    agents = agents.map { agent in
      agent.activity?.hasLapsed(at: time) == true ? agent.idle() : agent
    }
  }

  /// The activity after the note: `working` replaces it, `idle` ends it, and a heartbeat keeps
  /// it unless it has lapsed.
  private static func activity(
    after previous: AgentActivity?,
    hearing message: PresenceMessage,
    at time: Duration,
  ) -> AgentActivity? {
    switch message.kind {
    case .working:
      message.activity.map(AgentActivity.init)
    case .idle:
      previous?.ending(at: time)
    case .here, .leaving:
      previous?.hasLapsed(at: time) == true ? nil : previous
    }
  }

  /// The flags of the agents working on the diagram, in the order they connected.
  func flags(
    showing diagram: DiagramFingerprint,
    in shown: Diagram,
  ) -> [AgentFlag] {
    let agents = agents(showing: diagram)
    return zip(agents, AgentsSummary.names(of: agents)).compactMap { agent, name in
      guard let activity = agent.activity, activity.diagram == diagram else {
        return nil
      }

      let items = activity.items.reduce(into: Set<ItemIdentifier>()) { items, named in
        if let item = try? ItemIdentifier(validating: named) {
          items.formUnion(RecentChanges.items(showing: item, in: shown))
        }
      }
      guard !items.isEmpty else {
        return nil
      }

      return AgentFlag(agent: agent.id, name: name, color: agent.color, items: items)
    }
  }

  /// The agent known to have made the change of each of the items, as the change lands on the
  /// diagram at the time: an item named by exactly one standing activity on the diagram (working,
  /// or ended less than `AgentActivity.lingering` before) is that agent's; else, when exactly one
  /// agent's activity stands, every item is that agent's; else the item is nobody's.
  func owners(
    of items: Set<ItemIdentifier>,
    showing diagram: DiagramFingerprint,
    in shown: Diagram,
    at time: Duration,
  ) -> [ItemIdentifier: ChangeOwner] {
    let agents = agents(showing: diagram)
    let standing = zip(agents, AgentsSummary.names(of: agents)).compactMap { agent, name in
      agent.activity.flatMap { activity -> (ChangeOwner, Set<ItemIdentifier>)? in
        guard activity.diagram == diagram, !activity.hasLapsed(at: time) else {
          return nil
        }

        let owner = ChangeOwner(agent: agent.id, name: name, color: agent.color)
        return (owner, Self.named(by: activity, in: shown))
      }
    }
    var owners: [ItemIdentifier: ChangeOwner] = [:]
    for item in items {
      let namers = standing.filter { _, named in
        named.contains(item)
      }
      if namers.count == 1 {
        owners[item] = namers.first?.0
      } else if namers.isEmpty, standing.count == 1 {
        owners[item] = standing.first?.0
      }
    }
    return owners
  }

  /// The ids the activity names, and the boxes at the ends of each arrow among them that the
  /// diagram holds.
  private static func named(
    by activity: AgentActivity,
    in shown: Diagram,
  ) -> Set<ItemIdentifier> {
    activity.items.reduce(into: Set<ItemIdentifier>()) { named, id in
      if let item = try? ItemIdentifier(validating: id) {
        named.insert(item)
        named.formUnion(RecentChanges.items(showing: item, in: shown))
      }
    }
  }

  /// The colour the next agent to connect takes: the first, in the order they are handed out,
  /// that the fewest agents connected hold, so a freed colour goes next and a sixth agent goes
  /// round again.
  private var nextColor: AgentFlag.Color {
    let held = agents.reduce(into: [AgentFlag.Color: Int]()) { held, agent in
      held[agent.color, default: 0] += 1
    }
    let colors = AgentFlag.Color.allCases
    return colors.min { one, other in
      held[one, default: 0] < held[other, default: 0]
    } ?? .purple
  }

  /// The agents with the diagram open, in the order they connected.
  func agents(showing diagram: DiagramFingerprint) -> [ConnectedAgent] {
    agents.filter { agent in
      agent.diagrams.contains(diagram)
    }
  }
}
