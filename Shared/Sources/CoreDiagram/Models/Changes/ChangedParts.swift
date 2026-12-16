/// Which parts of one item differ between two diagrams.
///
/// Every difference between two items with the same id falls under at least one part.
public struct ChangedParts: OptionSet, Hashable, Sendable {
  /// The words: a shape's title, subtitle or detail, a connector's label or subtitle, a
  /// note's text, a figure's title or source.
  public static let text = ChangedParts(rawValue: 1 << 0)

  /// How it is drawn: a shape's form, icon, fill, outline, corner radius, badge, crossing
  /// out or preset name; a connector's line, heads, badge, crossing out or preset name.
  public static let style = ChangedParts(rawValue: 1 << 1)

  /// What it hangs on: a shape's container, a connector's ends, a note's pin, a figure's
  /// notation.
  public static let structure = ChangedParts(rawValue: 1 << 2)

  /// A shape's, note's or figure's position, now placed by a person at a point it was not at
  /// before.
  public static let moved = ChangedParts(rawValue: 1 << 3)

  /// Any other change of a shape's, note's or figure's position: placed or cleared by
  /// auto-layout, sent back to auto-layout, or the person flag changed with the point kept.
  public static let laidOut = ChangedParts(rawValue: 1 << 4)

  /// A shape's or figure's size.
  public static let size = ChangedParts(rawValue: 1 << 5)

  /// The parts as bits.
  public let rawValue: UInt8

  /// Creates a set of parts from its bits.
  public init(rawValue: UInt8) {
    self.rawValue = rawValue
  }
}
