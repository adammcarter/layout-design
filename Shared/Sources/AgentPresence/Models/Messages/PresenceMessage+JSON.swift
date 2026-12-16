import Foundation

extension PresenceMessage {
  /// A note read from its JSON, or nil when the text is over the size limit, malformed or
  /// refused by a limit.
  init?(json: String) {
    guard json.utf8.count <= Self.maximumJSONSize,
          let message = try? JSONDecoder().decode(Self.self, from: Data(json.utf8))
    else {
      return nil
    }

    self = message
  }

  /// The note as JSON text, or nil when it cannot be encoded.
  func encodedJSON() -> String? {
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
    guard let data = try? encoder.encode(self) else {
      return nil
    }

    return String(bytes: data, encoding: .utf8)
  }
}
