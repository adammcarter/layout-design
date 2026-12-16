/// How a line is drawn along its length.
public enum LinePattern: Equatable, Hashable, Sendable {
  /// An unbroken line.
  case solid

  /// A line of dashes.
  case dashed

  /// A line of dots.
  case dotted
}
