import AgentPresence
import CanvasRender

/// One agent the app has heard from: who it is, which diagrams it has open, what it is doing
/// and when it was last heard, as time since the app began listening. Display data only.
struct ConnectedAgent: Equatable, Sendable {
  /// The tool process's random id.
  let id: String

  /// The name the agent gives.
  let name: String

  /// The tool's process id, by which the app tells it has gone.
  let processIdentifier: Int32

  /// The diagrams the agent has open.
  let diagrams: [DiagramFingerprint]

  /// When the agent's last note was heard.
  let lastHeard: Duration

  /// What the agent is doing, or did within the last few seconds.
  let activity: AgentActivity?

  /// The colour of the agent's flag, kept while it stays connected.
  let color: AgentFlag.Color

  /// The agent a note describes, heard at the time, doing the activity, its flag in the colour.
  init(
    message: PresenceMessage,
    lastHeard: Duration,
    activity: AgentActivity? = nil,
    color: AgentFlag.Color = .purple,
  ) {
    id = message.agent.id
    name = message.agent.name
    processIdentifier = message.agent.processIdentifier
    diagrams = message.diagrams
    self.lastHeard = lastHeard
    self.activity = activity
    self.color = color
  }

  /// The agent with no activity.
  func idle() -> Self {
    Self(agent: self, activity: nil)
  }

  /// What the agent is doing on the diagram, in words, or "Idle".
  func status(
    showing diagram: DiagramFingerprint?,
    titles: (String) -> String?,
  ) -> String {
    guard let activity, activity.diagram == diagram else {
      return "Idle"
    }

    return ActivityWording.words(tool: activity.tool, items: activity.items, titles: titles)
  }

  private init(
    agent: Self,
    activity: AgentActivity?,
  ) {
    id = agent.id
    name = agent.name
    processIdentifier = agent.processIdentifier
    diagrams = agent.diagrams
    lastHeard = agent.lastHeard
    self.activity = activity
    color = agent.color
  }
}
