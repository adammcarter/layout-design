import CoreDiagram

/// One line of the window's Recent Changes.
struct RecentChange: Identifiable, Equatable, Sendable {
  /// The line's own number, never given to another line of the same window.
  let id: Int

  /// What kind of change the line says, which picks its symbol.
  let kind: ChangeKind

  /// What changed, in plain words.
  let words: String

  /// The shape, arrow, note or Mermaid card a click on the line shows, if any.
  let item: ItemIdentifier?
}
