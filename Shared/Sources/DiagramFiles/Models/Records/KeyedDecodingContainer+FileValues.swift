import CoreDiagram

extension KeyedDecodingContainer {
  /// The text at the key, or empty text when the key is missing.
  func decodeText(forKey key: Key) throws -> String {
    try decodeIfPresent(String.self, forKey: key) ?? ""
  }

  /// The id at the key; one that is not well formed is refused as malformed, by its place in
  /// the file and never by its text, which is the file's and may say anything.
  func decodeIdentifier(forKey key: Key) throws -> ItemIdentifier {
    try token(
      decode(String.self, forKey: key),
      at: key,
      reading: ItemIdentifier.init(validating:),
    )
  }

  func decodeIdentifierIfPresent(forKey key: Key) throws -> ItemIdentifier? {
    guard let text = try decodeIfPresent(String.self, forKey: key) else {
      return nil
    }

    return try token(text, at: key, reading: ItemIdentifier.init(validating:))
  }

  func decodePresetNameIfPresent(forKey key: Key) throws -> PresetName? {
    guard let text = try decodeIfPresent(String.self, forKey: key) else {
      return nil
    }

    return try token(text, at: key, reading: PresetName.init(validating:))
  }

  func decodeNotation(forKey key: Key) throws -> FigureNotation {
    try token(
      decode(String.self, forKey: key),
      at: key,
      reading: FigureNotation.init(validating:),
    )
  }

  /// The value a word at the key stands for; an unknown word is refused as malformed.
  func decodeWord<Value>(
    forKey key: Key,
    reading: (String) -> Value?,
  ) throws -> Value {
    let word = try decode(String.self, forKey: key)
    guard let value = reading(word) else {
      throw DiagramFileError.malformed(FilePath.describe(codingPath + [key]))
    }

    return value
  }

  func decodeWordIfPresent<Value>(
    forKey key: Key,
    reading: (String) -> Value?,
  ) throws -> Value? {
    guard contains(key) else {
      return nil
    }

    return try decodeWord(
      forKey: key,
      reading: reading,
    )
  }

  /// The token the text at the key makes; text that makes none is refused as malformed.
  private func token<Token>(
    _ text: String,
    at key: Key,
    reading: (String) throws(DiagramError) -> Token,
  ) throws -> Token {
    do {
      return try reading(text)
    } catch {
      throw DiagramFileError.malformed(FilePath.describe(codingPath + [key]))
    }
  }
}
