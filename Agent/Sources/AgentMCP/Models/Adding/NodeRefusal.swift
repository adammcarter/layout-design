import CorePresets

/// Why one node add_nodes was asked for cannot be made, before the diagram is even read.
enum NodeRefusal: Error, Equatable {
  /// A plain shape was given a tech; it carries the node's name and kind.
  case techOnPlainShape(
    name: String,
    kind: String,
  )

  /// A box or a group was given a colour; it carries the node's name and kind.
  case colorOnBox(
    name: String,
    kind: String,
  )

  /// A word names no preset.
  case unknownWord(PresetError)

  /// What is wrong and how to fix it.
  var sentence: String {
    switch self {
    case let .techOnPlainShape(name, kind):
      """
      "\(name)" is a \(kind), a plain shape, and a plain shape takes no tech. Leave tech \
      out (send tech "" to clear one it has), or make it a box such as service.
      """
    case let .colorOnBox(name, kind):
      """
      "\(name)" is a \(kind), which takes its colour from its kind. Leave color out, or \
      make it a plain shape such as rounded.
      """
    case let .unknownWord(error):
      Self.sentence(for: error)
    }
  }

  /// A word that names no preset, and the words to use instead.
  static func sentence(for error: PresetError) -> String {
    switch error {
    case let .unknownShapePreset(word):
      "\"\(word)\" is not a kind. Use one of the kinds add_nodes lists."
    case let .unknownConnectorPreset(word):
      "\"\(word)\" is not a kind of arrow. Use sync, async, data, depends or plain."
    case let .unknownConnectorEnds(word):
      "\"\(word)\" is not a choice of arrowheads. Use end, none or both."
    case let .unknownBadgePreset(word):
      "\"\(word)\" is not a status. Use existing, new, changed or removed."
    case let .unknownColorName(word):
      "\"\(word)\" is not a colour. Use one of the colours add_nodes lists."
    }
  }
}
