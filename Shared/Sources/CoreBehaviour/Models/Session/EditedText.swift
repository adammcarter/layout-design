/// Which text of an item is being edited in place.
public enum EditedText: Equatable, Hashable, Sendable {
  /// A shape's title.
  case shapeTitle

  /// A note's text, which may hold several lines.
  case noteText

  /// A connector's label; empty means the connector has none.
  case connectorLabel
}
