/// How a line or an outline is drawn.
public struct DiagramStroke: Equatable, Hashable, Sendable {
  /// The colour of the line; none when the diagram saves no colour and leaves it to the
  /// app.
  public var color: DiagramColor?

  /// The thickness of the line.
  public var width: Double

  /// Whether the line is solid, dashed or dotted.
  public var pattern: LinePattern

  /// Creates a value from every one of its fields.
  public init(
    color: DiagramColor?,
    width: Double,
    pattern: LinePattern,
  ) {
    self.color = color
    self.width = width
    self.pattern = pattern
  }
}
