import CoreDiagram

/// What a change from outside did, as plain lines for Recent Changes: one for each thing a person
/// would notice, in sentence case, titles as the person sees them. A position changed by layout
/// alone, or a new order alone, says nothing. Arrows and notes that leave with their box, and
/// notes that leave with their arrow, are folded into that line; arrows and notes that arrive
/// with their box keep their own.
///
/// Its words are the app's own, apart from the agent tool's summary (AgentMCP), which tells an
/// agent what a person changed by ids.
enum ChangeWords {
  /// The most characters a title keeps in a line, its ellipsis included.
  static let longestTitle = 40

  /// The lines for the difference from the diagram before to the one after: the diagram's own,
  /// then its boxes, arrows, notes and Mermaid cards, each added, then removed, then changed.
  static func lines(
    of difference: DiagramDifference,
    from before: Diagram,
    to after: Diagram,
  ) -> [ChangeLine] {
    diagramLines(difference)
      + shapeLines(difference)
      + connectorLines(difference, from: before, to: after)
      + noteLines(difference)
      + figureLines(difference)
  }

  /// A title as a line shows it: on one line, cut to `longestTitle` with an ellipsis.
  static func shown(_ title: String) -> String {
    let flat = title.split(whereSeparator: \.isNewline).joined(separator: " ")
    guard flat.count > longestTitle else {
      return flat
    }

    return String(flat.prefix(longestTitle - 1)) + "\u{2026}"
  }

  /// A box as a line names it: its title, or "a box" when it has none.
  static func name(of shape: DiagramShape) -> String {
    shape.title.isEmpty ? "a box" : shown(shape.title)
  }

  /// The parts of a change a person would notice: all but a position changed by layout.
  static func noticed(_ parts: ChangedParts) -> ChangedParts {
    parts.subtracting(.laidOut)
  }

  private static func diagramLines(_ difference: DiagramDifference) -> [ChangeLine] {
    var lines: [ChangeLine] = []
    if let title = difference.titleChange {
      let words = title.after.isEmpty
        ? "Changed the diagram's title"
        : "Renamed the diagram to \(shown(title.after))"
      lines.append(ChangeLine(kind: .changed, words: words, item: nil))
    }
    if difference.directionChange != nil {
      lines.append(ChangeLine(kind: .changed, words: "Changed the diagram's direction", item: nil))
    }
    return lines
  }

  private static func shapeLines(_ difference: DiagramDifference) -> [ChangeLine] {
    let added = difference.shapes.added.map { shape in
      ChangeLine(kind: .added, words: "Added \(name(of: shape))", item: shape.id)
    }
    let removed = difference.shapes.removed.map { shape in
      ChangeLine(kind: .removed, words: "Removed \(name(of: shape))", item: nil)
    }
    let changed = difference.shapes.changed.compactMap { change -> ChangeLine? in
      let parts = noticed(change.parts)
      guard !parts.isEmpty else {
        return nil
      }

      let (before, after) = (change.before, change.after)
      let isRename = parts == .text
        && before.subtitle == after.subtitle
        && before.detail == after.detail
        && !before.title.isEmpty
        && !after.title.isEmpty
      let words = isRename
        ? "Renamed \(shown(before.title)) to \(shown(after.title))"
        : "Changed \(name(of: after))"
      return ChangeLine(kind: .changed, words: words, item: after.id)
    }
    return added + removed + changed
  }
}
