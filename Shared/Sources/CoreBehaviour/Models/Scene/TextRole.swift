/// What a piece of text in the scene is, which decides its font in the drawing layer.
public enum TextRole: Equatable, Hashable, Sendable {
  /// A shape's title.
  case title

  /// A shape's subtitle, under its title.
  case subtitle

  /// A frame's title, in a label above its top-left corner.
  case frameTitle

  /// A badge's text.
  case badge

  /// A connector's label.
  case connectorLabel

  /// A connector's subtitle, under its label.
  case connectorSubtitle

  /// A line of a note's text.
  case note
}
