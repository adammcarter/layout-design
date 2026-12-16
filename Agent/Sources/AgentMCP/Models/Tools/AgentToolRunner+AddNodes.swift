import CoreBehaviour
import CoreDiagram

extension AgentToolRunner {
  /// add_nodes: adds every node as one batch from outside a window, so nothing already drawn
  /// moves and each new box is saved where it lands; all of them, or none.
  func addNodes(_ arguments: ToolArguments) throws(AgentToolError) -> String {
    let name = try DiagramName(validating: arguments.string("diagram") ?? "")

    var requests: [NodeRequest] = []
    for fields in arguments.objects("nodes") {
      do throws(NodeRefusal) {
        try requests.append(NodeRequest(fields))
      } catch {
        throw .nodeRefused(error)
      }
    }

    let measurer = measurer
    var made: [ItemIdentifier] = []
    _ = try updateDiagram(named: name, startingFrom: nil) { diagram in
      made = []
      var running = diagram
      var edits: [DiagramEdit] = []
      for request in requests {
        let identifier = try request.identifier(in: running)
        let edit = try DiagramEdit.addShape(request.makeShape(id: identifier))
        running = try running.applying([edit])
        edits.append(edit)
        made.append(identifier)
      }

      return try diagram.applyingFromOutside(edits, measurer: measurer)
    }

    guard !made.isEmpty else {
      return "Added nothing: nodes was empty."
    }

    let identifiers = made.map(\.rawValue).joined(separator: ", ")
    return "Added \(made.count) to \(name.rawValue), with these ids in order: \(identifiers)."
  }
}
