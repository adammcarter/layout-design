import CoreDiagram

/// One line of what a change from outside did, in plain words, with the item a click on it shows:
/// none for something removed or a line about the whole diagram.
struct ChangeLine: Equatable, Sendable {
  /// What kind of change the line says, which picks its symbol.
  let kind: ChangeKind

  /// What changed, in sentence case, titles as the person sees them.
  let words: String

  /// The shape, arrow, note or Mermaid card to show, if any.
  let item: ItemIdentifier?
}
