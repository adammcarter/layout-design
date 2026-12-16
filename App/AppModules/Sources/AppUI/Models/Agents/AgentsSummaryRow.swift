/// One row of a window's agents popover: the agent's name, numbered when repeated, and what it
/// is doing on the window's diagram.
struct AgentsSummaryRow: Equatable, Sendable {
  /// The name to show, such as "Claude Code 2".
  let name: String

  /// What the agent is doing, such as "Changing Storefront", or "Idle".
  let status: String
}
