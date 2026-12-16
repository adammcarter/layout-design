import CoreBehaviour
import CoreDiagram

extension AgentToolRunner {
  /// add_edges: adds every arrow as one batch from outside a window, between boxes already in
  /// the diagram, so nothing already drawn moves; all of them, or none.
  func addEdges(_ arguments: ToolArguments) throws(AgentToolError) -> String {
    let name = try DiagramName(validating: arguments.string("diagram") ?? "")

    var requests: [EdgeRequest] = []
    for fields in arguments.objects("edges") {
      do throws(EdgeRefusal) {
        try requests.append(EdgeRequest(fields))
      } catch {
        throw .edgeRefused(error)
      }
    }

    let measurer = measurer
    var made: [ItemIdentifier] = []
    _ = try updateDiagram(named: name, startingFrom: nil) { diagram in
      made = []
      var running = diagram
      var edits: [DiagramEdit] = []
      for request in requests {
        try ItemLookup.checkAttachable(request.from, in: running)
        try ItemLookup.checkAttachable(request.to, in: running)
        let identifier = try request.identifier(in: running)
        let edit = try DiagramEdit.addConnector(request.makeConnector(id: identifier))
        running = try running.applying([edit])
        edits.append(edit)
        made.append(identifier)
      }

      return try diagram.applyingFromOutside(edits, measurer: measurer)
    }

    guard !made.isEmpty else {
      return "Added nothing: edges was empty."
    }

    let identifiers = made.map(\.rawValue).joined(separator: ", ")
    return "Added \(made.count) to \(name.rawValue), with these ids in order: \(identifiers)."
  }
}
