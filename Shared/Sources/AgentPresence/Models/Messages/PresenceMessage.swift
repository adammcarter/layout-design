import Foundation

/// One live note from an agent's tool to the app: who the agent is, which diagrams it has open
/// and, while it works, what it is doing. Display only: it carries no path and no content.
public struct PresenceMessage: Equatable, Sendable, Codable {
  /// What the note says about the agent.
  public enum Kind: String, Sendable, Codable {
    /// The agent is connected; sent on connecting, every few seconds and when its open
    /// diagrams change.
    case here
    /// A tool call has started; the note carries its activity.
    case working
    /// The tool call has ended.
    case idle
    /// The tool is ending.
    case leaving
  }

  /// The most diagrams a note may name.
  public static let maximumDiagramCount = 20

  /// The most bytes a note may take as JSON.
  public static let maximumJSONSize = 16 * 1024

  /// The agent the note is from.
  public let agent: PresenceAgent

  /// The note's place among this agent's notes; it only goes up.
  public let sequence: Int

  /// What the note says.
  public let kind: Kind

  /// The diagrams this agent has open.
  public let diagrams: [DiagramFingerprint]

  /// What the agent is doing; present only with `.working`.
  public let activity: PresenceActivity?

  private enum CodingKeys: String, CodingKey {
    case agent
    case sequence
    case kind
    case diagrams
    case activity
  }

  /// A note, or nil when a limit is passed, the sequence is negative, or the activity is
  /// missing from `.working` or given with another kind.
  ///
  /// - Parameters:
  ///   - agent: The agent the note is from.
  ///   - sequence: The note's place among the agent's notes.
  ///   - kind: What the note says.
  ///   - diagrams: The diagrams the agent has open.
  ///   - activity: What the agent is doing, only with `.working`.
  public init?(
    agent: PresenceAgent,
    sequence: Int,
    kind: Kind,
    diagrams: [DiagramFingerprint],
    activity: PresenceActivity?,
  ) {
    guard sequence >= 0,
          diagrams.count <= Self.maximumDiagramCount,
          (kind == .working) == (activity != nil)
    else {
      return nil
    }

    self.agent = agent
    self.sequence = sequence
    self.kind = kind
    self.diagrams = diagrams
    self.activity = activity
    guard let json = encodedJSON(), json.utf8.count <= Self.maximumJSONSize else {
      return nil
    }
  }

  /// Reads a note, refusing one the limits refuse.
  ///
  /// - Parameter decoder: The decoder holding the note's fields.
  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    guard let message = try Self(
      agent: container.decode(PresenceAgent.self, forKey: .agent),
      sequence: container.decode(Int.self, forKey: .sequence),
      kind: container.decode(Kind.self, forKey: .kind),
      diagrams: container.decode([DiagramFingerprint].self, forKey: .diagrams),
      activity: container.decodeIfPresent(PresenceActivity.self, forKey: .activity),
    ) else {
      throw DecodingError.dataCorruptedError(
        forKey: .kind,
        in: container,
        debugDescription: "A note passes its limits or pairs its activity with the wrong kind.",
      )
    }

    self = message
  }
}
