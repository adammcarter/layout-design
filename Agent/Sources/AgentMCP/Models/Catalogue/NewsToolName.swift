/// The tools that tell the agent what the person changed, by the name an agent calls; served
/// after the drawing tools.
enum NewsToolName: String, CaseIterable, Sendable {
  case getChanges = "get_changes"
  case closeDiagram = "close_diagram"
}
