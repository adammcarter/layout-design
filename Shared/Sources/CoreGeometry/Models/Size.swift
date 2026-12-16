/// A width and a height.
///
/// Both are expected to be zero or more. Nothing checks or normalises a negative value.
public struct Size: Equatable, Hashable, Sendable {
  /// The size with no width and no height.
  public static let zero = Size(
    width: 0,
    height: 0,
  )

  /// The horizontal extent, expected to be zero or more.
  public var width: Double

  /// The vertical extent, expected to be zero or more.
  public var height: Double

  /// Creates a size from its two dimensions.
  public init(
    width: Double,
    height: Double,
  ) {
    self.width = width
    self.height = height
  }
}
