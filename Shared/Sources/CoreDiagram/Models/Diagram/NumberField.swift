/// A stored number, or group of numbers, that the diagram's rules check.
public enum NumberField: Equatable, Hashable, Sendable {
  /// A shape's fill colour.
  case fill

  /// A shape's outline colour.
  case outlineColor

  /// A shape's outline width.
  case outlineWidth

  /// A shape's corner radius.
  case cornerRadius

  /// A shape's or connector's badge colour.
  case badgeColor

  /// A connector's line colour.
  case lineColor

  /// A connector's line width.
  case lineWidth

  /// A shape's, note's or figure's position.
  case position

  /// A shape's or figure's size.
  case size
}
