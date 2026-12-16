/// What an agent is doing now: which tool it runs on which diagram, and the items it names.
public struct PresenceActivity: Equatable, Sendable, Codable {
  /// The most characters a tool's name may have.
  public static let maximumToolLength = 40

  /// The most items an activity may name.
  public static let maximumItemCount = 50

  /// The most characters an item's id may have.
  public static let maximumItemLength = 120

  /// The diagram the tool works on.
  public let diagram: DiagramFingerprint

  /// The tool's own name, such as `add_nodes`.
  public let tool: String

  /// The ids of the items the call names or makes.
  public let items: [String]

  private enum CodingKeys: String, CodingKey {
    case diagram
    case tool
    case items
  }

  /// An activity, or nil when the tool is empty or a limit is passed.
  ///
  /// - Parameters:
  ///   - diagram: The diagram the tool works on.
  ///   - tool: The tool's own name.
  ///   - items: The ids of the items the call names or makes.
  public init?(
    diagram: DiagramFingerprint,
    tool: String,
    items: [String],
  ) {
    guard !tool.isEmpty,
          tool.count <= Self.maximumToolLength,
          items.count <= Self.maximumItemCount,
          items.allSatisfy({ item in
            !item.isEmpty && item.count <= Self.maximumItemLength
          })
    else {
      return nil
    }

    self.diagram = diagram
    self.tool = tool
    self.items = items
  }

  /// Reads an activity, refusing one the limits refuse.
  ///
  /// - Parameter decoder: The decoder holding the activity's fields.
  public init(from decoder: any Decoder) throws {
    let container = try decoder.container(keyedBy: CodingKeys.self)
    guard let activity = try Self(
      diagram: container.decode(DiagramFingerprint.self, forKey: .diagram),
      tool: container.decode(String.self, forKey: .tool),
      items: container.decode([String].self, forKey: .items),
    ) else {
      throw DecodingError.dataCorruptedError(
        forKey: .items,
        in: container,
        debugDescription: "An activity's tool or items pass their limits.",
      )
    }

    self = activity
  }
}
