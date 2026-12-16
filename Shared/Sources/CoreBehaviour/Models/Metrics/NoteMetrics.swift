/// Every number a note's layout uses.
enum NoteMetrics {
  static let width = 220.0
  static let padding = (horizontal: 11.0, vertical: 9.0)
  static let lineGap = 2.0

  /// The room a line of text has inside the card.
  static let textWidth = width - padding.horizontal * 2
}
