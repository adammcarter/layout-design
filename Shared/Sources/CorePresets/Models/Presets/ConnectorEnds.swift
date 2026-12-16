import CoreDiagram

/// A word for which ends of a connector have a head.
public enum ConnectorEnds: Hashable, Sendable, CaseIterable {
  /// A head at the end only; the word is "end".
  case end

  /// No head at either end; the word is "none".
  case neither

  /// A head at both ends; the word is "both".
  case both

  /// The word for these ends: "end", "none" or "both".
  public var word: String {
    switch self {
    case .end:
      "end"
    case .neither:
      "none"
    case .both:
      "both"
    }
  }

  /// The ends named by the word, matched exactly.
  ///
  /// - Throws: `PresetError.unknownConnectorEnds`, carrying the word, when no choice has it.
  public init(word: String) throws(PresetError) {
    guard let ends = Self.allCases.first(where: { $0.word == word }) else {
      throw .unknownConnectorEnds(word)
    }

    self = ends
  }

  /// Which ends of the connector have a head, or nil when only the start has one.
  public init?(describing connector: DiagramConnector) {
    switch (connector.startHead, connector.endHead) {
    case (nil, nil):
      self = .neither
    case (nil, .some):
      self = .end
    case (.some, .some):
      self = .both
    case (.some, nil):
      return nil
    }
  }

  /// Sets which ends of the connector have a head. The head keeps the connector's existing
  /// style, the end head's first, else the start head's, else filled.
  public func apply(to connector: inout DiagramConnector) {
    let head = connector.endHead ?? connector.startHead ?? .filled

    switch self {
    case .end:
      connector.startHead = nil
      connector.endHead = head
    case .neither:
      connector.startHead = nil
      connector.endHead = nil
    case .both:
      connector.startHead = head
      connector.endHead = head
    }
  }
}
