/// Spells a coding path the way the file's errors name a value, such as "shapes[0].fill".
enum FilePath {
  static func describe(_ codingPath: [any CodingKey]) -> String {
    codingPath.reduce(into: "") { path, key in
      if let index = key.intValue {
        path += "[\(index)]"
      } else if path.isEmpty {
        path = key.stringValue
      } else {
        path += ".\(key.stringValue)"
      }
    }
  }

  /// The longest field name a file error names.
  static let longestPlainWord = 32

  /// Whether a field's name is short and only ASCII letters, digits, `_` and `-`, and so safe
  /// to name in an error: a longer or stranger one could carry a sentence of its own.
  static func isPlainWord(_ name: String) -> Bool {
    !name.isEmpty && name.utf8.count <= longestPlainWord && name.utf8.allSatisfy { byte in
      (byte >= UInt8(ascii: "a") && byte <= UInt8(ascii: "z"))
        || (byte >= UInt8(ascii: "A") && byte <= UInt8(ascii: "Z"))
        || (byte >= UInt8(ascii: "0") && byte <= UInt8(ascii: "9"))
        || byte == UInt8(ascii: "_") || byte == UInt8(ascii: "-")
    }
  }

  /// The file error for a decoding error: every one is a value that is missing, of the
  /// wrong type or unreadable, except a problem with the data as a whole.
  static func fileError(for error: DecodingError) -> DiagramFileError {
    switch error {
    case let .typeMismatch(_, context),
         let .valueNotFound(_, context):
      .malformed(describe(context.codingPath))
    case let .keyNotFound(key, context):
      .malformed(describe(path(context.codingPath, endingWith: key)))
    case let .dataCorrupted(context):
      context.codingPath.isEmpty ? .notADiagramFile : .malformed(describe(context.codingPath))
    @unknown default:
      .notADiagramFile
    }
  }

  private static func path(
    _ codingPath: [any CodingKey],
    endingWith key: any CodingKey,
  ) -> [any CodingKey] {
    guard codingPath.last?.stringValue != key.stringValue else {
      return codingPath
    }

    return codingPath + [key]
  }
}
