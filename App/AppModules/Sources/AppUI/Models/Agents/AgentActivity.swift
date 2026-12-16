import AgentPresence

/// What an agent is doing, or last did, as its `working` note said: the tool, its diagram and
/// the item ids it named, and when its `idle` note came. A call lasts milliseconds, so what it
/// did stays shown for `lingering` after it ends. Untrusted display data: the tool and ids are
/// never shown as received.
struct AgentActivity: Equatable, Sendable {
  /// How long a finished activity stays shown.
  static let lingering = Duration.seconds(3)

  /// The diagram the tool works on.
  let diagram: DiagramFingerprint

  /// The tool's own name, as the note gave it.
  let tool: String

  /// The ids of the items the call names or makes, as the note gave them.
  let items: [String]

  /// When the call's `idle` note was heard; nil while it runs.
  private(set) var ended: Duration?

  /// The activity a `working` note carries, running.
  init(_ activity: PresenceActivity) {
    diagram = activity.diagram
    tool = activity.tool
    items = activity.items
  }

  /// The activity, ended at the time unless it had already ended.
  func ending(at time: Duration) -> Self {
    var ended = self
    ended.ended = self.ended ?? time
    return ended
  }

  /// Whether the activity ended long enough before the time to stop being shown.
  func hasLapsed(at time: Duration) -> Bool {
    guard let ended else {
      return false
    }

    return time - ended >= Self.lingering
  }
}
