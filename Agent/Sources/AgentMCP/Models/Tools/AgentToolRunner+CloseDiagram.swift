extension AgentToolRunner {
  /// close_diagram: marks the diagram closed for this reader, so the hook and the watcher tell
  /// nothing more about it; its seen copy is kept, so reopening it tells what the person changed
  /// meanwhile. The diagram's file is not touched.
  func closeDiagram(_ arguments: ToolArguments) throws(AgentToolError) -> String {
    let name = try DiagramName(validating: arguments.string("diagram") ?? "")
    seen.close(project.fileURL(for: name))
    return """
    Closed \(name.rawValue): you will not be told about the person's edits to it any more. \
    The file is kept; open_diagram opens it again and tells what they changed meanwhile.
    """
  }
}
