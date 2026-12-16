public extension Diagram {
  /// The edits that, applied to the diagram these edits give, give this diagram back.
  ///
  /// Each edit is taken back to the value it replaced when its turn came: a title, a
  /// direction, a whole shape, connector or note, a position (none included), a size, or the
  /// place of a reordered item in its list. An
  /// add is taken back by removing what it added. A removal is taken back by putting back
  /// everything it took, each item at its place in its list, and by giving each shape that
  /// moved up out of a removed one its container back. The edits come back last first, so
  /// `diagram.applying(edits).applying(reversed)` equals `diagram` exactly, the order of
  /// every list included. Every batch that can be applied can be reversed, so the result is
  /// never nil.
  ///
  /// - Throws: The `DiagramError` that `applying(_:)` throws for the same edits.
  func reversing(_ edits: [DiagramEdit]) throws(DiagramError) -> [DiagramEdit]? {
    var draft = DiagramDraft(self)
    var steps: [[DiagramEdit]] = []
    steps.reserveCapacity(edits.count)
    for edit in edits {
      let before = draft
      try draft.apply(edit)
      try steps.append(before.reverse(of: edit, leadingTo: draft))
    }

    _ = try Diagram(
      title: draft.title,
      direction: draft.direction,
      shapes: draft.shapes,
      connectors: draft.connectors,
      notes: draft.notes,
      figures: draft.figures,
    )
    return steps.reversed().flatMap(\.self)
  }
}
