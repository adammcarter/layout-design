import CoreBehaviour
import CoreDiagram

extension AgentToolRunner {
  /// remove_items: removes every item asked for as one batch from outside a window, so nothing
  /// left moves. A box takes its arrows and their notes, an arrow its notes, and a group's
  /// contents move up out of it. An id not in the diagram refuses the whole call.
  func removeItems(_ arguments: ToolArguments) throws(AgentToolError) -> String {
    let name = try DiagramName(validating: arguments.string("diagram") ?? "")
    var asked: [String] = []
    for identifier in arguments.strings("ids") where !asked.contains(identifier) {
      asked.append(identifier)
    }
    guard !asked.isEmpty else {
      return "Removed nothing: ids was empty."
    }

    let measurer = measurer
    var removed: [ItemIdentifier] = []
    let update = try updateDiagram(named: name, startingFrom: nil) { diagram in
      let unknown = asked.filter { !ItemLookup.contains($0, in: diagram) }
      guard unknown.isEmpty else {
        throw ItemRefusal.notInDiagram(unknown)
      }

      removed = try asked.map(ItemIdentifier.init(validating:))
      var running = diagram
      var edits: [DiagramEdit] = []
      for identifier in asked where ItemLookup.contains(identifier, in: running) {
        let edit = try DiagramEdit.remove(ItemIdentifier(validating: identifier))
        running = try running.applying([edit])
        edits.append(edit)
      }

      return try diagram.applyingFromOutside(edits, measurer: measurer)
    }

    return RemovalReport.sentence(
      diagram: name.rawValue,
      asked: removed,
      difference: DiagramDifference(from: update.before, to: update.after),
    )
  }
}
