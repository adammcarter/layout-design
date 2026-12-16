import CoreGeometry

/// A link between two rectangles of a routing, each named by its place in the list of
/// rectangles.
public struct RoutingLink: Equatable, Hashable, Sendable {
  /// The place of the rectangle the link starts at.
  public var from: Int

  /// The place of the rectangle the link ends at.
  public var to: Int

  /// The room the link's label takes; zero when it has none.
  public var label: Size

  /// Creates a value from every one of its fields.
  public init(
    from: Int,
    to: Int,
    label: Size = .zero,
  ) {
    self.from = from
    self.to = to
    self.label = label
  }
}
