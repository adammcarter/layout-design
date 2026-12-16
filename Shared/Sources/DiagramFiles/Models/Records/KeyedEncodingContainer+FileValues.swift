extension KeyedEncodingContainer {
  /// Writes the text at the key, leaving the key out when the text is empty.
  mutating func encodeText(
    _ text: String,
    forKey key: Key,
  ) throws {
    if !text.isEmpty {
      try encode(text, forKey: key)
    }
  }
}
