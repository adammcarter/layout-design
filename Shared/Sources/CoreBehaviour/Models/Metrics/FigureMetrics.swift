/// Every number a figure's card uses: room all round the picture, and a strip on top for the title
/// when there is one. The lead engineer's.
enum FigureMetrics {
  /// The room between the card's edge and the picture, or the title, on every side.
  static let padding = 12.0

  /// The height of the title's line.
  static let titleHeight = 16.0

  /// The gap between the title's line and the picture.
  static let titleGap = 8.0

  /// The height the title takes on top of the picture, gap included.
  static let titleStrip = titleHeight + titleGap
}
