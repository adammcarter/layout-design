/// The room a group keeps between each of its sides and the boxes inside it.
public struct ArrangementPadding: Equatable, Hashable, Sendable {
  /// No room on any side.
  public static let none = ArrangementPadding(top: 0, left: 0, bottom: 0, right: 0)

  /// The room above the boxes.
  public var top: Double

  /// The room to the left of the boxes.
  public var left: Double

  /// The room below the boxes.
  public var bottom: Double

  /// The room to the right of the boxes.
  public var right: Double

  /// Creates a value from every one of its fields.
  public init(
    top: Double,
    left: Double,
    bottom: Double,
    right: Double,
  ) {
    self.top = top
    self.left = left
    self.bottom = bottom
    self.right = right
  }
}
