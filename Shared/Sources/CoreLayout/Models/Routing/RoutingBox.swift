import CoreGeometry

/// A rectangle that links are routed between and round.
public struct RoutingBox: Equatable, Hashable, Sendable {
  /// Where the rectangle sits.
  public var frame: Rect

  /// Whether the rectangle is open, as a group that holds others is: a link that ends on
  /// it, or on a rectangle it holds, may run through it. Every other link goes round it.
  public var isOpen: Bool

  /// The place in the list of the rectangle that holds this one; none when nothing does.
  public var container: Int?

  /// Creates a value from every one of its fields.
  public init(
    frame: Rect,
    isOpen: Bool = false,
    container: Int? = nil,
  ) {
    self.frame = frame
    self.isOpen = isOpen
    self.container = container
  }
}
