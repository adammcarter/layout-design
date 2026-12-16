/// A small label shown on a shape or a connector.
public struct DiagramBadge: Equatable, Hashable, Sendable {
  /// The words on the badge.
  public var text: String

  /// The colour of the badge.
  public var color: DiagramColor

  /// Creates a value from every one of its fields.
  public init(
    text: String,
    color: DiagramColor,
  ) {
    self.text = text
    self.color = color
  }
}
