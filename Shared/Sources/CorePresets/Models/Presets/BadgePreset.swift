import CoreDiagram

/// A word for a change status, shown as a badge on a shape or connector.
///
/// A badge preset sets only the badge and whether the item is crossed out; it never touches
/// the outline or the line. It is read back from an exact match of the stored badge.
public enum BadgePreset: Hashable, Sendable, CaseIterable {
  /// The item is new.
  case new

  /// The item has changed.
  case changed

  /// The item is removed, and is crossed out.
  case removed

  /// The preset's word, the same as its case name.
  public var word: String {
    String(describing: self)
  }

  /// The preset named by the word, matched exactly.
  ///
  /// - Throws: `PresetError.unknownBadgePreset`, carrying the word, when no preset has it.
  public init(word: String) throws(PresetError) {
    guard let preset = Self.allCases.first(where: { $0.word == word }) else {
      throw .unknownBadgePreset(word)
    }

    self = preset
  }

  /// The preset whose badge, text and colour, the shape shows exactly; nil otherwise.
  public init?(describing shape: DiagramShape) {
    self.init(matching: shape.badge)
  }

  /// The preset whose badge, text and colour, the connector shows exactly; nil otherwise.
  public init?(describing connector: DiagramConnector) {
    self.init(matching: connector.badge)
  }

  private init?(matching badge: DiagramBadge?) {
    guard
      let badge,
      let preset = Self.allCases.first(where: { preset in
        Palette.badge(for: preset) == badge
      })
    else {
      return nil
    }

    self = preset
  }

  /// Removes any badge from the shape and stops it being crossed out.
  public static func clear(from shape: inout DiagramShape) {
    shape.badge = nil
    shape.isCrossedOut = false
  }

  /// Removes any badge from the connector and stops it being crossed out.
  public static func clear(from connector: inout DiagramConnector) {
    connector.badge = nil
    connector.isCrossedOut = false
  }

  /// Sets the shape's badge to this preset's, crossed out only for removed.
  public func apply(to shape: inout DiagramShape) {
    shape.badge = Palette.badge(for: self)
    shape.isCrossedOut = self == .removed
  }

  /// Sets the connector's badge to this preset's, crossed out only for removed.
  public func apply(to connector: inout DiagramConnector) {
    connector.badge = Palette.badge(for: self)
    connector.isCrossedOut = self == .removed
  }
}
