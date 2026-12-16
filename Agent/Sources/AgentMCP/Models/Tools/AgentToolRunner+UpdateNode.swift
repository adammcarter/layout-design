import CoreBehaviour
import CoreDiagram
import DiagramFiles

extension AgentToolRunner {
  /// update_node: changes only the fields given on one box, group or plain shape, from outside
  /// a window, so its id, its saved place and its size stay, and nothing else moves.
  func updateNode(_ arguments: ToolArguments) throws(AgentToolError) -> String {
    let name = try DiagramName(validating: arguments.string("diagram") ?? "")
    let change = try NodeChange(arguments)

    let measurer = measurer
    let update = try updateDiagram(named: name, startingFrom: nil) { diagram in
      let shape = try ItemLookup.shape(change.identifier, in: diagram)
      let changed = try change.apply(to: shape)
      guard changed != shape else {
        return diagram
      }

      return try diagram.applyingFromOutside([.changeShape(changed)], measurer: measurer)
    }

    return Self.changeSentence(for: change.identifier, in: name, update)
  }

  /// What a change to one item did: changed it, or found it already so.
  static func changeSentence(
    for identifier: String,
    in name: DiagramName,
    _ update: DiagramFileUpdate,
  ) -> String {
    guard update.after != update.before else {
      return "\(identifier) already had those values; nothing changed."
    }

    return "Changed \(identifier) in \(name.rawValue)."
  }
}
