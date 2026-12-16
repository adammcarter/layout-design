/// The tools this server serves, by the name an agent calls.
enum AgentToolName: String, CaseIterable, Sendable {
  case openDiagram = "open_diagram"
  case listDiagrams = "list_diagrams"
  case getDiagram = "get_diagram"
  case setDiagram = "set_diagram"
  case addNodes = "add_nodes"
  case updateNode = "update_node"
  case addEdges = "add_edges"
  case updateEdge = "update_edge"
  case addNote = "add_note"
  case removeItems = "remove_items"
}
