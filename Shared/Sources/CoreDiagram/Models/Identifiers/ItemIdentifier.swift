/// The name of one item in a diagram: a shape, a connector or a note.
///
/// An identifier is 1 to 48 characters of lowercase ASCII letters, digits and hyphens,
/// starting with a letter or digit, so it reads well in a file, a log line and a prompt
/// without escaping. The only way to make one is `init(validating:)`, so every
/// identifier is well formed.
public struct ItemIdentifier: Hashable, Sendable, CustomStringConvertible {
  /// The longest identifier, in characters.
  public static let maximumLength = TokenSyntax.maximumLength

  /// The identifier's text, exactly as it was given.
  public let rawValue: String

  /// The identifier's text, the same as `rawValue`.
  public var description: String {
    rawValue
  }

  /// Creates an identifier from text, refusing any text that is not well formed.
  ///
  /// - Throws: `DiagramError.invalidIdentifier`, carrying the refused text, when
  ///   `isWellFormed(_:)` is false for it.
  public init(validating text: String) throws(DiagramError) {
    guard Self.isWellFormed(text) else {
      throw .invalidIdentifier(text)
    }

    rawValue = text
  }

  /// Whether the text is 1 to 48 lowercase ASCII letters, digits and hyphens that starts
  /// with a letter or digit.
  ///
  /// The text is checked byte by byte on its UTF-8 form, so no Unicode folding can let a
  /// near miss through.
  public static func isWellFormed(_ text: String) -> Bool {
    TokenSyntax.isWellFormed(text)
  }
}
