extension AgentToolRunner {
  /// get_diagram: the diagram as saved now, in the agent's words, followed by what the person
  /// changed since this reader last saw it; this reader has now seen it.
  func getDiagram(_ arguments: ToolArguments) throws(AgentToolError) -> String {
    let name = try DiagramName(validating: arguments.string("diagram") ?? "")
    let diagram = try readDiagram(named: name)
    markRead(diagram, named: name)
    return DiagramReadout.json(of: diagram)
  }
}
