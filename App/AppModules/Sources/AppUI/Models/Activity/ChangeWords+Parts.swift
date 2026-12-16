import CoreDiagram

extension ChangeWords {
  // MARK: - Arrows

  /// Lines for arrows, named by the boxes at their ends: in the diagram after for an added or
  /// changed arrow, before for a removed one. An arrow removed with a box says nothing.
  static func connectorLines(
    _ difference: DiagramDifference,
    from before: Diagram,
    to after: Diagram,
  ) -> [ChangeLine] {
    let removedWithShapes = Set(difference.shapes.removed.flatMap { shape in
      difference.connectorsRemoved(withShape: shape.id).map(\.id)
    })
    let earlier = names(in: before)
    let later = names(in: after)
    let added = difference.connectors.added.map { connector in
      ChangeLine(
        kind: .connected,
        words: "Connected \(ends(of: connector, by: later, joinedBy: "to"))",
        item: connector.id,
      )
    }
    let removed = difference.connectors.removed.filter { connector in
      !removedWithShapes.contains(connector.id)
    }.map { connector in
      ChangeLine(kind: .removed, words: "Removed \(arrow(connector, by: earlier))", item: nil)
    }
    let changed = difference.connectors.changed.compactMap { change -> ChangeLine? in
      noticed(change.parts).isEmpty
        ? nil
        : ChangeLine(
          kind: .changed,
          words: "Changed \(arrow(change.after, by: later))",
          item: change.after.id,
        )
    }
    return added + removed + changed
  }

  private static func arrow(
    _ connector: DiagramConnector,
    by names: [ItemIdentifier: String],
  ) -> String {
    "the arrow from \(ends(of: connector, by: names, joinedBy: "to"))"
  }

  private static func ends(
    of connector: DiagramConnector,
    by names: [ItemIdentifier: String],
    joinedBy word: String,
  ) -> String {
    "\(names[connector.from] ?? "a box") \(word) \(names[connector.to] ?? "a box")"
  }

  /// Each box's name as a line says it, by its identifier.
  private static func names(in diagram: Diagram) -> [ItemIdentifier: String] {
    var names: [ItemIdentifier: String] = [:]
    for shape in diagram.shapes {
      names[shape.id] = name(of: shape)
    }
    return names
  }

  // MARK: - Notes

  /// Lines for notes, each "a note". A note removed with its box or arrow says nothing.
  static func noteLines(_ difference: DiagramDifference) -> [ChangeLine] {
    let removedItems = difference.shapes.removed.map(\.id) + difference.connectors.removed.map(\.id)
    let removedWithItems = Set(removedItems.flatMap { item in
      difference.notesRemoved(with: item).map(\.id)
    })
    let added = difference.notes.added.map { note in
      ChangeLine(kind: .added, words: "Added a note", item: note.id)
    }
    let removed = difference.notes.removed.filter { note in
      !removedWithItems.contains(note.id)
    }.map { _ in
      ChangeLine(kind: .removed, words: "Removed a note", item: nil)
    }
    let changed = difference.notes.changed.compactMap { change -> ChangeLine? in
      noticed(change.parts).isEmpty
        ? nil
        : ChangeLine(kind: .changed, words: "Changed a note", item: change.after.id)
    }
    return added + removed + changed
  }

  // MARK: - Mermaid cards

  /// Lines for Mermaid cards, named by their title, or "a Mermaid card" when they have none.
  static func figureLines(_ difference: DiagramDifference) -> [ChangeLine] {
    let added = difference.figures.added.map { figure in
      ChangeLine(kind: .added, words: "Added \(name(of: figure))", item: figure.id)
    }
    let removed = difference.figures.removed.map { figure in
      ChangeLine(kind: .removed, words: "Removed \(name(of: figure))", item: nil)
    }
    let changed = difference.figures.changed.compactMap { change -> ChangeLine? in
      let parts = noticed(change.parts)
      guard !parts.isEmpty else {
        return nil
      }

      let (before, after) = (change.before, change.after)
      let isRename = parts == .text
        && before.source == after.source
        && !before.title.isEmpty
        && !after.title.isEmpty
      let words = isRename
        ? "Renamed \(shown(before.title)) to \(shown(after.title))"
        : "Changed \(name(of: after))"
      return ChangeLine(kind: .changed, words: words, item: after.id)
    }
    return added + removed + changed
  }

  private static func name(of figure: DiagramFigure) -> String {
    figure.title.isEmpty ? "a Mermaid card" : shown(figure.title)
  }
}
