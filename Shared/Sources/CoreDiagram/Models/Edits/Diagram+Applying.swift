public extension Diagram {
  /// The diagram with every edit made, in order.
  ///
  /// The edits are made on a copy. Each must be possible when its turn comes: an add needs a
  /// free id and what the item points at; a change, move, resize or removal needs the item,
  /// of a sort the edit can change. The finished result is then checked against every rule,
  /// as `init(title:direction:shapes:connectors:notes:figures:)`
  /// checks it. An empty list gives
  /// back the same diagram.
  ///
  /// - Throws: The `DiagramError` naming the first edit that cannot be made, or the first
  ///   rule the result breaks, with the ids involved. Nothing is changed.
  func applying(_ edits: [DiagramEdit]) throws(DiagramError) -> Diagram {
    var draft = DiagramDraft(self)
    for edit in edits {
      try draft.apply(edit)
    }

    return try Diagram(
      title: draft.title,
      direction: draft.direction,
      shapes: draft.shapes,
      connectors: draft.connectors,
      notes: draft.notes,
      figures: draft.figures,
    )
  }
}
