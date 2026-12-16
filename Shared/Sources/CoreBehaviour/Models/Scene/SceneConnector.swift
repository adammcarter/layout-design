import CoreDiagram
import CoreGeometry

/// One connector as the drawing layer draws it: plain numbers, worked out from the diagram.
public struct SceneConnector: Equatable, Hashable, Sendable {
  /// The connector's identifier in the diagram.
  public var id: ItemIdentifier

  /// The corners of the line, from the outline of the shape it starts at to the outline of
  /// the shape it ends at; always at least two.
  public var points: [Point]

  /// The line as it is drawn, which the drawing rules may differ from the stored one. A
  /// head is drawn in the line's colour.
  public var line: DiagramStroke

  /// The arrowhead at the start, if there is one.
  public var startHead: SceneHead?

  /// The arrowhead at the end, if there is one.
  public var endHead: SceneHead?

  /// The label, if the connector has a label or a subtitle.
  public var label: SceneLabel?

  /// The badge, if the connector has one.
  public var badge: SceneBadge?

  /// The point its route centres its label on, in the scene's units: where a new label goes.
  /// The origin for a connector made from plain values.
  public var labelPoint = Point.zero

  /// Whether the connector is selected, which the canvas shows by drawing its line and
  /// heads in the accent colour and a ring round its label. False unless the scene is marked
  /// with `DiagramScene.selecting(_:)`.
  public var isSelected: Bool

  /// Creates a value from every one of its fields; a connector is not selected unless it
  /// says so.
  public init(
    id: ItemIdentifier,
    points: [Point],
    line: DiagramStroke,
    startHead: SceneHead?,
    endHead: SceneHead?,
    label: SceneLabel?,
    badge: SceneBadge?,
    isSelected: Bool = false,
  ) {
    self.id = id
    self.points = points
    self.line = line
    self.startHead = startHead
    self.endHead = endHead
    self.label = label
    self.badge = badge
    self.isSelected = isSelected
  }
}
