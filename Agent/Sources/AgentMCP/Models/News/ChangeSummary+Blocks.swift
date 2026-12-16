import CoreDiagram

extension ChangeSummary {
  /// The Mermaid blocks the person added, removed or changed: a new title, new text or a new
  /// notation. A move or a new size is told with the boxes' moves and sizes.
  static func blockLines(_ difference: DiagramDifference) -> [String] {
    let added = difference.figures.added.map { figure in
      "added Mermaid block \(named(figure))"
    }
    let removed = difference.figures.removed.map { figure in
      "removed Mermaid block \(named(figure))"
    }
    let changed = difference.figures.changed.compactMap { change -> String? in
      let parts = blockParts(change.before, change.after)
      if parts == [retitling(change.after)] {
        return """
        retitled Mermaid block \(named(change.before)) to \(quotedOrNone(change.after.title))
        """
      }
      return parts.isEmpty
        ? nil
        : "changed Mermaid block \(named(change.before)): " + parts.joined(separator: ", ")
    }
    return added + removed + changed
  }

  private static func blockParts(
    _ before: DiagramFigure,
    _ after: DiagramFigure,
  ) -> [String] {
    var parts: [String] = []
    if before.title != after.title {
      parts.append(retitling(after))
    }
    if before.source != after.source {
      parts.append("new text")
    }
    if before.notation != after.notation {
      parts.append("notation " + fromTo(before.notation.rawValue, after.notation.rawValue))
    }
    return parts
  }

  /// The retitle part of a block's change: the new title only, as the line names the block by
  /// its old one.
  private static func retitling(_ after: DiagramFigure) -> String {
    "retitled to \(quotedOrNone(after.title))"
  }

  private static func named(_ figure: DiagramFigure) -> String {
    figure.title.isEmpty ? figure.id.rawValue : "\(figure.id.rawValue) \(quoted(figure.title))"
  }
}
