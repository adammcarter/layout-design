/// What a line of Recent Changes says happened, which picks the symbol it shows.
enum ChangeKind: CaseIterable, Equatable, Sendable {
  /// A box, note or Mermaid card was added.
  case added

  /// Something was removed.
  case removed

  /// Something was renamed or otherwise changed, the diagram's own title and direction included.
  case changed

  /// An arrow was added between two boxes.
  case connected

  /// One line standing for a change of many lines ("Changed 19 items").
  case summary

  /// The SF Symbol a line of this kind shows.
  var symbolName: String {
    switch self {
    case .added:
      "plus"
    case .removed:
      "minus"
    case .changed:
      "pencil"
    case .connected:
      "arrow.right"
    case .summary:
      "square.grid.2x2"
    }
  }
}
