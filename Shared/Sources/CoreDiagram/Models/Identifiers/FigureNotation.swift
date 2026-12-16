/// The name of the notation a figure's source is written in, kept as a plain label.
///
/// CoreDiagram stores it and never interprets it. It follows the same rule as a preset name:
/// 1 to 48 lowercase ASCII letters, digits and hyphens, starting with a letter or digit. The
/// only way to make one is `init(validating:)`, so every notation is well formed.
public struct FigureNotation: Hashable, Sendable, CustomStringConvertible {
  /// The notation's text, exactly as it was given.
  public let rawValue: String

  /// The notation's text, the same as `rawValue`.
  public var description: String {
    rawValue
  }

  /// Creates a notation from text, refusing any text that is not well formed.
  ///
  /// - Throws: `DiagramError.invalidFigureNotation`, carrying the refused text, when
  ///   `isWellFormed(_:)` is false for it.
  public init(validating text: String) throws(DiagramError) {
    guard Self.isWellFormed(text) else {
      throw .invalidFigureNotation(text)
    }

    rawValue = text
  }

  /// Whether the text is 1 to 48 lowercase ASCII letters, digits and hyphens that starts
  /// with a letter or digit, checked byte by byte on its UTF-8 form.
  public static func isWellFormed(_ text: String) -> Bool {
    TokenSyntax.isWellFormed(text)
  }
}
