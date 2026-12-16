/// One connector between two items in a diagram, with its style stored as plain values.
public struct DiagramConnector: Equatable, Hashable, Sendable {
  /// The connector's identifier.
  public var id: ItemIdentifier

  /// The item the connector starts at.
  public var from: ItemIdentifier

  /// The item the connector ends at.
  public var to: ItemIdentifier

  /// The text on the connector; empty means none.
  public var label: String

  /// The text under the label; empty means none.
  public var subtitle: String

  /// How the line is drawn.
  public var line: DiagramStroke

  /// The arrowhead at the start, or none.
  public var startHead: ConnectorHead?

  /// The arrowhead at the end, or none.
  public var endHead: ConnectorHead?

  /// The badge shown on the connector, if any.
  public var badge: DiagramBadge?

  /// Whether the connector is drawn crossed out.
  public var isCrossedOut: Bool

  /// The name of the preset the connector came from, if any; stored, never interpreted.
  public var presetName: PresetName?

  /// Creates a value from every one of its fields.
  public init(
    id: ItemIdentifier,
    from: ItemIdentifier,
    to: ItemIdentifier,
    label: String,
    subtitle: String,
    line: DiagramStroke,
    startHead: ConnectorHead?,
    endHead: ConnectorHead?,
    badge: DiagramBadge?,
    isCrossedOut: Bool,
    presetName: PresetName?,
  ) {
    self.id = id
    self.from = from
    self.to = to
    self.label = label
    self.subtitle = subtitle
    self.line = line
    self.startHead = startHead
    self.endHead = endHead
    self.badge = badge
    self.isCrossedOut = isCrossedOut
    self.presetName = presetName
  }
}
