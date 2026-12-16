import CoreGeometry

/// A box to arrange.
public struct ArrangementBox: Equatable, Hashable, Sendable {
  /// The room the box takes. A box that holds others takes the room they need instead.
  public var size: Size

  /// The place in the list of the box that holds this one, as a group holds what is inside
  /// it; none for a box that is in no group.
  public var container: Int?

  /// Creates a value from every one of its fields.
  public init(
    size: Size,
    container: Int? = nil,
  ) {
    self.size = size
    self.container = container
  }
}
