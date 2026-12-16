import MCP

/// Checks a call's arguments against the schema value its tool was advertised with, so what is
/// checked and what the client was shown cannot drift apart. It knows the parts of a schema the
/// catalogue uses: type (one name or a list), enum, properties, required, additionalProperties,
/// items, minItems and maxItems.
enum ArgumentCheck {
  static func check(
    _ arguments: [String: Value],
    against schema: Value,
  ) throws(ArgumentViolation) {
    try check(
      .object(arguments),
      against: schema,
      at: "",
    )
  }

  private static func check(
    _ value: Value,
    against schema: Value,
    at path: String,
  ) throws(ArgumentViolation) {
    guard let rules = schema.objectValue else {
      return
    }

    let types = rules["type"].map(Self.types(in:)) ?? []
    if !types.isEmpty, !types.contains(where: value.isOfType) {
      let wanted = types.joined(separator: " or ")
      throw ArgumentViolation("\(name(path)) must be a \(wanted), not \(value.summary).")
    }
    if let allowed = rules["enum"]?.arrayValue, !allowed.contains(value) {
      let choices = allowed.map(\.summary).joined(separator: ", ")
      throw ArgumentViolation("\(name(path)) is \(value.summary), not one of \(choices).")
    }

    if case let .object(fields) = value {
      try checkFields(fields, against: rules, at: path)
    }
    if case let .array(items) = value {
      try checkCount(items.count, against: rules, at: path)
      if let itemSchema = rules["items"] {
        for (index, item) in items.enumerated() {
          try check(item, against: itemSchema, at: "\(path)[\(index)]")
        }
      }
    }
  }

  /// Checks an array's length against the least and most items its schema allows.
  private static func checkCount(
    _ count: Int,
    against rules: [String: Value],
    at path: String,
  ) throws(ArgumentViolation) {
    if case let .int(least) = rules["minItems"], count < least {
      throw ArgumentViolation(
        "\(name(path)) must hold at least \(items(least)), not \(count).",
      )
    }
    if case let .int(most) = rules["maxItems"], count > most {
      throw ArgumentViolation("\(name(path)) must hold at most \(items(most)), not \(count).")
    }
  }

  private static func items(_ count: Int) -> String {
    count == 1 ? "1 item" : "\(count) items"
  }

  private static func checkFields(
    _ fields: [String: Value],
    against rules: [String: Value],
    at path: String,
  ) throws(ArgumentViolation) {
    let properties = rules["properties"]?.objectValue ?? [:]
    let required = rules["required"]?.arrayValue?.compactMap(\.stringValue) ?? []

    if let missing = required.first(where: { fields[$0] == nil }) {
      throw ArgumentViolation("\(name(path)) needs \"\(missing)\".")
    }
    if rules["additionalProperties"] == .bool(false),
       let unknown = fields.keys.sorted().first(where: { properties[$0] == nil })
    {
      let known = properties.isEmpty
        ? "nothing"
        : properties.keys.sorted().joined(separator: ", ")
      throw ArgumentViolation(
        "\(name(path)) has \"\(unknown)\", which it does not take; it takes \(known).",
      )
    }

    for key in fields.keys.sorted() {
      if let field = fields[key], let schema = properties[key] {
        try check(field, against: schema, at: path.isEmpty ? key : "\(path).\(key)")
      }
    }
  }

  /// The type names a schema's type allows: one name, or a list of them.
  private static func types(in type: Value) -> [String] {
    if let one = type.stringValue {
      return [one]
    }

    return type.arrayValue?.compactMap(\.stringValue) ?? []
  }

  private static func name(_ path: String) -> String {
    path.isEmpty ? "The arguments" : path
  }
}

private extension Value {
  func isOfType(_ type: String) -> Bool {
    switch (type, self) {
    case ("string", .string), ("boolean", .bool), ("array", .array), ("object", .object),
         ("integer", .int), ("null", .null):
      true
    case ("string", _), ("boolean", _), ("array", _), ("object", _), ("integer", _), ("null", _):
      false
    default:
      true
    }
  }

  var summary: String {
    switch self {
    case let .string(text):
      "\"\(text)\""
    case .null:
      "null"
    case .bool, .int, .double:
      description
    case .data:
      "data"
    case .array:
      "an array"
    case .object:
      "an object"
    }
  }
}
