/// A colour stored as its red, green, blue and opacity values.
///
/// Each value is expected to be from 0 to 1; nothing here checks it.
public struct DiagramColor: Equatable, Hashable, Sendable {
  /// The red value, from 0 to 1.
  public var red: Double

  /// The green value, from 0 to 1.
  public var green: Double

  /// The blue value, from 0 to 1.
  public var blue: Double

  /// How opaque the colour is, from 0 (clear) to 1 (solid).
  public var opacity: Double

  /// Creates a value from every one of its fields.
  public init(
    red: Double,
    green: Double,
    blue: Double,
    opacity: Double,
  ) {
    self.red = red
    self.green = green
    self.blue = blue
    self.opacity = opacity
  }
}
