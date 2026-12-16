import CoreBehaviour
import CoreDiagram

extension AgentToolRunner {
  /// update_edge: changes only the fields given on one arrow, from outside a window, so its id
  /// stays, even when its ends change, and nothing else moves.
  func updateEdge(_ arguments: ToolArguments) throws(AgentToolError) -> String {
    let name = try DiagramName(validating: arguments.string("diagram") ?? "")
    let change = try EdgeChange(arguments)

    let measurer = measurer
    let update = try updateDiagram(named: name, startingFrom: nil) { diagram in
      let connector = try ItemLookup.connector(change.identifier, in: diagram)
      for end in [change.from, change.to].compactMap(\.self) {
        try ItemLookup.checkAttachable(end.rawValue, in: diagram)
      }
      let changed = try change.apply(to: connector)
      guard changed != connector else {
        return diagram
      }

      return try diagram.applyingFromOutside([.changeConnector(changed)], measurer: measurer)
    }

    return Self.changeSentence(for: change.identifier, in: name, update)
  }
}
