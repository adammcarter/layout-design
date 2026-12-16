/// The name of the preset a shape or connector was made from, kept as a plain label.
///
/// CoreDiagram stores it and never interprets it. It follows the same rule as an item
/// identifier: 1 to 48 lowercase ASCII letters, digits and hyphens, starting with a letter
/// or digit. The only way to make one is `init(validating:)`, so every name is well formed.
public struct PresetName: Hashable, Sendable, CustomStringConvertible {
  /// The name's text, exactly as it was given.
  public let rawValue: String

  /// The name's text, the same as `rawValue`.
  public var description: String {
    rawValue
  }

  /// Creates a preset name from text, refusing any text that is not well formed.
  ///
  /// - Throws: `DiagramError.invalidPresetName`, carrying the refused text, when
  ///   `isWellFormed(_:)` is false for it.
  public init(validating text: String) throws(DiagramError) {
    guard Self.isWellFormed(text) else {
      throw .invalidPresetName(text)
    }

    rawValue = text
  }

  /// Whether the text is 1 to 48 lowercase ASCII letters, digits and hyphens that starts
  /// with a letter or digit, checked byte by byte on its UTF-8 form.
  public static func isWellFormed(_ text: String) -> Bool {
    TokenSyntax.isWellFormed(text)
  }
}
