/// The agent a tool process serves, as the app may show it.
public struct PresenceAgent: Hashable, Sendable, Codable {
  /// The most characters a name may have.
  public static let maximumNameLength = 60

  /// The most characters an id may have.
  public static let maximumIdentifierLength = 64

  /// One id per tool process, random, so two sessions never share one.
  public let id: String

  /// The name to show, such as "Claude Code".
  public let name: String

  /// The tool's own process id, by which the app can tell it has gone.
  public let processIdentifier: Int32

  private enum CodingKeys: String, CodingKey {
    case id
    case name
    case processIdentifier
  }

  /// An agent, or nil when the id or name is empty or over its limit.
  ///
  /// - Parameters:
  ///   - id: The tool process's random id.
  ///   - name: The name to show.
  ///   - processIdentifier: The tool's process id.
  public init?(
    id: String,
    name: String,
    processIdentifier: Int32,
  ) {
    guard !id.isEmpty,
          id.count <= Self.maximumIdentifierLength,
          !name.isEmpty,
          name.count <= Self.maximumNameLength
    else {
      return nil
    }

    self.id = id
    self.name = name
    self.processIdentifier = processIdentifier
  }

  /// Reads an agent, refusing one the limits refuse.
  ///
  /// - Parameter decoder: The decoder holding the agent's fields.
  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    guard let agent = try Self(
      id: container.decode(String.self, forKey: .id),
      name: container.decode(String.self, forKey: .name),
      processIdentifier: container.decode(Int32.self, forKey: .processIdentifier),
    ) else {
      throw DecodingError.dataCorruptedError(
        forKey: .name,
        in: container,
        debugDescription: "An agent's id or name is empty or too long.",
      )
    }

    self = agent
  }
}
