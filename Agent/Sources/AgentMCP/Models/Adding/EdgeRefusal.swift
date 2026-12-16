import CorePresets

/// Why an arrow add_edges, update_edge or set_diagram was asked for cannot be made.
enum EdgeRefusal: Error, Equatable {
  /// An arrow of a kind other than plain has no label; it carries its ends and kind.
  case labelMissing(
    from: String,
    to: String,
    kind: String,
  )

  /// An arrow of a kind other than plain was given arrowheads; it carries its ends and kind.
  case arrowsOnTypedArrow(
    from: String,
    to: String,
    kind: String,
  )

  /// A word names no preset.
  case unknownWord(PresetError)

  /// What is wrong and how to fix it.
  var sentence: String {
    switch self {
    case let .labelMissing(from, to, kind):
      """
      The \(kind) arrow from \(from) to \(to) needs a label saying what flows or why. Give it \
      a label, or make it plain.
      """
    case let .arrowsOnTypedArrow(from, to, kind):
      """
      The \(kind) arrow from \(from) to \(to) takes its arrowheads from its kind; only a plain \
      connector takes arrows. Leave arrows out, or make it plain.
      """
    case let .unknownWord(error):
      NodeRefusal.sentence(for: error)
    }
  }

  /// Checks an arrow's words against its kind: every kind but plain needs a label, and only
  /// plain takes arrowheads. A nil label is not checked.
  static func check(
    kind: ConnectorPreset,
    label: String?,
    hasArrows: Bool,
    from: String,
    to: String,
  ) throws(EdgeRefusal) {
    guard kind != .plain else {
      return
    }
    if let label, label.allSatisfy(\.isWhitespace) {
      throw .labelMissing(from: from, to: to, kind: kind.word)
    }
    guard !hasArrows else {
      throw .arrowsOnTypedArrow(from: from, to: to, kind: kind.word)
    }
  }
}
