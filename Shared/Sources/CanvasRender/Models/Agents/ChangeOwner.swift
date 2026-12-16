/// The agent a change from outside is known to belong to: its own id, never shown, the name its
/// tab shows and its colour. The change ring round an item it changed is drawn in that colour
/// with the name; a change nobody is known for rings in grey with no name. Kept in memory only.
public struct ChangeOwner: Hashable, Sendable {
  /// The agent's own id, never shown.
  public let agent: String

  /// The name the tab shows, such as "Claude Code 2".
  public let name: String

  /// The agent's colour.
  public let color: AgentFlag.Color

  /// The owner of the id, named and coloured.
  public init(
    agent: String,
    name: String,
    color: AgentFlag.Color,
  ) {
    self.agent = agent
    self.name = name
    self.color = color
  }
}
