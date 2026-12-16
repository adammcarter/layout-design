import CoreDiagram

/// A word for a kind of connector, and the plain properties it stands for.
///
/// A connector made or restyled from a preset remembers the preset's word as its preset
/// name, which is how the kind is read back.
public enum ConnectorPreset: Hashable, Sendable, CaseIterable {
  /// A call that waits for its answer.
  case sync

  /// A message that does not wait.
  case async

  /// Data flowing or being stored.
  case data

  /// One item needing the other to work.
  case depends

  /// A plain line.
  case plain

  /// The preset's word, the same as its case name.
  public var word: String {
    String(describing: self)
  }

  /// The preset named by the word, matched exactly.
  ///
  /// - Throws: `PresetError.unknownConnectorPreset`, carrying the word, when no preset has it.
  public init(word: String) throws(PresetError) {
    guard let preset = Self.allCases.first(where: { $0.word == word }) else {
      throw .unknownConnectorPreset(word)
    }

    self = preset
  }

  /// The preset the connector remembers, or nil when it remembers none or one not in this
  /// list.
  public init?(describing connector: DiagramConnector) {
    guard
      let name = connector.presetName,
      let preset = Self.allCases.first(where: { $0.word == name.rawValue })
    else {
      return nil
    }

    self = preset
  }

  /// A new connector in this preset's look, with no badge and not crossed out.
  public func makeConnector(
    id: ItemIdentifier,
    from: ItemIdentifier,
    to: ItemIdentifier,
    label: String,
    subtitle: String,
  ) -> DiagramConnector {
    DiagramConnector(
      id: id,
      from: from,
      to: to,
      label: label,
      subtitle: subtitle,
      line: Palette.line(for: self),
      startHead: nil,
      endHead: Palette.endHead(for: self),
      badge: nil,
      isCrossedOut: false,
      presetName: try? PresetName(validating: word),
    )
  }

  /// Rewrites the connector's line, heads and preset name to this preset's, and keeps
  /// everything else.
  public func apply(to connector: inout DiagramConnector) {
    connector.line = Palette.line(for: self)
    connector.startHead = nil
    connector.endHead = Palette.endHead(for: self)
    connector.presetName = try? PresetName(validating: word)
  }
}
