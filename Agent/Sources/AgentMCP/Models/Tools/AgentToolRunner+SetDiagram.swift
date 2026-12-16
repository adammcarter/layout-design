import CoreBehaviour
import CoreDiagram

extension AgentToolRunner {
  /// set_diagram: replaces the whole diagram with the one asked for, as one batch from outside
  /// a window, all or nothing. A box already in the file keeps its saved place and size; every
  /// new item is saved where it lands. Mermaid blocks are kept as they are, and a new item may
  /// not take a block's id. Refused, writing nothing, while the person has edits
  /// this reader has not seen, checked against the diagram as read inside the update.
  func setDiagram(_ arguments: ToolArguments) throws(AgentToolError) -> String {
    let name = try DiagramName(validating: arguments.string("diagram") ?? "")
    let rewrite = try DiagramRewrite(arguments)

    let measurer = measurer
    let unseen = seen.seenDiagram(for: project.fileURL(for: name))?.diagram
    let update = try updateDiagram(named: name, startingFrom: nil) { diagram in
      if let unseen, DiagramDifference(from: unseen, to: diagram).isNoticeable {
        throw UnseenEdits()
      }

      let ends = rewrite.edges.flatMap { edge in [edge.from, edge.to] }
      for identifier in ends + rewrite.notes.compactMap(\.about) {
        try ItemLookup.checkAttachable(identifier, in: diagram)
      }
      let target = try rewrite.target()
      try ItemLookup.checkFreeOfFigures(
        target.shapes.map(\.id) + target.connectors.map(\.id) + target.notes.map(\.id),
        in: diagram,
      )
      let edits = rewrite.edits(replacing: diagram, with: target)
      return try diagram.applyingFromOutside(edits, measurer: measurer)
    }

    let after = update.after
    let difference = DiagramDifference(from: update.before, to: after)
    let removed = difference.shapes.removed.map(\.id) + difference.connectors.removed.map(\.id)
      + difference.notes.removed.map(\.id)
    var parts = [
      Self.listing("nodes", after.shapes.map(\.id)),
      Self.listing("edges", after.connectors.map(\.id)),
      Self.listing("notes", after.notes.map(\.id)),
    ]
    if !removed.isEmpty {
      parts.append(Self.listing("removed", removed))
    }
    if !after.figures.isEmpty {
      parts.append(Self.listing("Mermaid blocks kept", after.figures.map(\.id)))
    }
    return "Set \(name.rawValue): " + parts.joined(separator: "; ") + "."
  }

  private static func listing(
    _ heading: String,
    _ identifiers: [ItemIdentifier],
  ) -> String {
    let names = identifiers.isEmpty ? "none" : identifiers.map(\.rawValue).joined(separator: ", ")
    return "\(heading) \(names)"
  }
}
