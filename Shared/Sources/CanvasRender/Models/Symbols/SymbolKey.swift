import CoreGraphics

/// What makes one SF Symbol image differ from another: its name, its point size, its weight and
/// the colour it is drawn in.
public struct SymbolKey: Hashable, Sendable {
  /// The SF Symbol's name.
  public var symbolName: String

  /// The symbol's point size.
  public var pointSize: Double

  /// The symbol's weight, as the raw value of a font weight.
  public var weight: Double

  /// The one colour every layer of the symbol is drawn in.
  public var color: CGColor

  /// Creates a value from every one of its fields.
  public init(
    symbolName: String,
    pointSize: Double,
    weight: Double,
    color: CGColor,
  ) {
    self.symbolName = symbolName
    self.pointSize = pointSize
    self.weight = weight
    self.color = color
  }
}
