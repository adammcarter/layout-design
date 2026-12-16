import CoreDiagram

/// An agent's flag on the canvas: its outline round each item it is working on, in its colour,
/// and a tab with its name on one of them. Display only: never part of the diagram, never saved,
/// never on the undo stack and never in a picture the agent's tool asks for.
public struct AgentFlag: Equatable, Sendable {
  /// One of the five colours the app hands agents, in the order it hands them out; the canvas
  /// paints each as the system colour of its name.
  public enum Color: CaseIterable, Sendable {
    case purple
    case orange
    case pink
    case green
    case teal
  }

  /// The agent's own id, never shown: what keeps one flag the same flag as it moves.
  public let agent: String

  /// The name the tab shows, such as "Claude Code 2".
  public let name: String

  /// The agent's colour.
  public let color: Color

  /// The items the agent is working on; an item the scene does not hold is left out.
  public let items: Set<ItemIdentifier>

  /// The flag of the agent, named and coloured, on the items.
  public init(
    agent: String,
    name: String,
    color: Color,
    items: Set<ItemIdentifier>,
  ) {
    self.agent = agent
    self.name = name
    self.color = color
    self.items = items
  }
}
