import MCP

/// A call's arguments once they keep to the tool's schema, read by name.
struct ToolArguments {
  let values: [String: Value]

  func string(_ key: String) -> String? {
    values[key]?.stringValue
  }

  func bool(_ key: String) -> Bool? {
    values[key]?.boolValue
  }

  func strings(_ key: String) -> [String] {
    values[key]?.arrayValue?.compactMap(\.stringValue) ?? []
  }

  func objects(_ key: String) -> [[String: Value]] {
    values[key]?.arrayValue?.compactMap(\.objectValue) ?? []
  }
}
