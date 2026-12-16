/// What can go wrong when a word is turned into a preset.
public enum PresetError: Error, Equatable, Sendable {
  /// The word names no shape preset; it carries the word as given.
  case unknownShapePreset(String)

  /// The word names no connector preset; it carries the word as given.
  case unknownConnectorPreset(String)

  /// The word names no choice of connector ends; it carries the word as given.
  case unknownConnectorEnds(String)

  /// The word names no badge preset; it carries the word as given.
  case unknownBadgePreset(String)

  /// The word names no colour; it carries the word as given.
  case unknownColorName(String)
}
