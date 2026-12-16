import AgentPresence

/// What a window's agents button says about the agents connected to its diagram: their names
/// in connection order, a repeated name numbered ("Claude Code 2"), what each is doing, and the
/// words for its tooltip and accessibility label.
struct AgentsSummary: Equatable, Sendable {
  /// The names to list, in connection order.
  let names: [String]

  /// The rows to list, in connection order.
  let rows: [AgentsSummaryRow]

  /// The summary of the agents, given in connection order, on the window's diagram; an item an
  /// agent names shows only as the title the lookup gives for its id. With no diagram every
  /// agent is idle.
  init(
    agents: [ConnectedAgent],
    showing diagram: DiagramFingerprint? = nil,
    titles: (String) -> String? = { _ in nil },
  ) {
    names = Self.names(of: agents)
    rows = zip(agents, names).map { agent, name in
      AgentsSummaryRow(name: name, status: agent.status(showing: diagram, titles: titles))
    }
  }

  /// The names of the agents, given in connection order, as the popover lists them: a name
  /// already listed numbered ("Claude Code 2").
  static func names(of agents: [ConnectedAgent]) -> [String] {
    var seen: [String: Int] = [:]
    return agents.map { agent in
      let count = seen[agent.name, default: 0] + 1
      seen[agent.name] = count
      return count == 1 ? agent.name : "\(agent.name) \(count)"
    }
  }

  /// Whether any agent is connected, so the button shows filled in the accent colour.
  var isConnected: Bool {
    !names.isEmpty
  }

  /// The button's tooltip and accessibility label.
  var label: String {
    switch names.count {
    case 0:
      "No agents connected"
    case 1:
      "\(names[0]) is connected"
    default:
      "\(names.count) agents connected"
    }
  }
}
