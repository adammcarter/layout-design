import CoreDiagram
import CorePresets

/// The status words an agent sends and reads: a badge preset's word, or existing, which is no
/// badge at all and so is never read back.
enum StatusWord {
  static let existing = "existing"
  static let words = [existing] + BadgePreset.allCases.map(\.word)

  /// The badge the word stands for; nil for existing.
  static func badge(for word: String) throws(PresetError) -> BadgePreset? {
    guard word != existing else {
      return nil
    }

    return try BadgePreset(word: word)
  }

  /// Shows the badge on the shape, or takes any badge away for none.
  static func apply(
    _ badge: BadgePreset?,
    to shape: inout DiagramShape,
  ) {
    guard let badge else {
      BadgePreset.clear(from: &shape)
      return
    }

    badge.apply(to: &shape)
  }

  /// Shows the badge on the connector, or takes any badge away for none.
  static func apply(
    _ badge: BadgePreset?,
    to connector: inout DiagramConnector,
  ) {
    guard let badge else {
      BadgePreset.clear(from: &connector)
      return
    }

    badge.apply(to: &connector)
  }
}
